## SettingsWindow — everything in Settings, with what each does. It takes effect at once, and
## the world behind the window isn't darkened, so the player sees what it does.
class_name SettingsWindow
extends ModalWindow

const WINDOW_SIZE := Vector2(620.0, 680.0)
const ROW: float = 26.0
## What the size of the interface can be, in the order of clicks.
const SIZES: Array[float] = [1.0, 0.9, 0.8, 0.7, 0.6]
const CONTROL_SIZE := Vector2(200.0, 24.0)

## A heading alone, or an id in Settings, its name, what it does, and for a slider its
## lowest and highest value.
const ROWS: Array[Array] = [
	["Drone feed"],
	[&"feed_on", "Drone feed (F3)", "The game as a drone sends it to an old television."],
	[&"feed_strength", "Strength", "How much of the effect there is.", 0.0, 1.0],
	[&"feed_interference", "Interference", "Snow, echoes and torn lines, as with a bad antenna.", 0.0, 1.0],
	[&"feed_glow", "Glow", "Bright things shine into what is around them.", 0.0, 1.0],
	[&"feed_afterimage", "Afterimage", "What moves leaves a short trail, as the tube fades slowly.", 0.0, 1.0],
	[&"feed_softness", "Softness", "How little detail the tape kept.", 0.0, 1.0],
	[&"feed_glass", "Glass", "The bowed rim of the tube, and a reflection on it.", 0.0, 1.0],
	[&"feed_readout", "Camera readout", "Clock, heading and height, written into the picture."],
	[&"feed_over_interface", "Over the interface", "Off keeps buttons and text sharp, and only the world looks like that."],
	["Saving, window and camera"],
	[&"autosave", "Autosave", "Saves the run every five minutes, and when you leave it."],
	[&"full_screen", "Full screen", "Fill the whole screen."],
	[&"interface_size", "Interface size", "Smaller panels and letters leave more of the map open."],
	[&"edge_panning", "Move at the edges", "The camera moves while the cursor is at an edge of the window."],
	[&"pan_speed", "Camera speed", "For the arrow keys and the edges of the window.", 0.25, 2.5],
	[&"camera_sway", "Camera wobble", "It swings like a drone that settles, each time it has moved.", 0.0, 1.0],
	["Performance and records"],
	[&"show_performance", "Show it (F4)", "What takes how much of the time of every frame."],
	[&"record_performance", "Record it", "Writes it into the folder telemetry of the game, for every run. It stays on this computer."],
	[&"record_fights", "Record fights", "Who fought whom and where, for balancing. At most 100 MB, the oldest runs go first. It stays on this computer."],
]

static var _open: SettingsWindow = null

var _foot: Label = null


static func open(tree: SceneTree) -> void:
	if not is_open():
		_open = SettingsWindow.new()
		tree.root.add_child(_open)


static func is_open() -> bool:
	return is_instance_valid(_open) and not _open.is_queued_for_deletion()


func _ready() -> void:
	# Below the Handbook, like the other windows.
	layer = 40
	make_plate(WINDOW_SIZE, "Settings")
	shade.color.a = 0.0
	plate.screens = [Rect2(EDGE, HEAD_HEIGHT, -EDGE, -EDGE)]
	var defaults := add_right_button("Defaults", 106.0, Settings.reset)
	defaults.offset_left -= 16.0
	var y := HEAD_HEIGHT + 8.0
	for row: Array in ROWS:
		_add_row(row, y)
		y += ROW
	_foot = UiArt.label("", UiArt.TEXT_DIM)
	_foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_foot.size.x = WINDOW_SIZE.x - (EDGE + 14.0) * 2.0
	_foot.position = Vector2(EDGE + 14.0, y + 4.0)
	plate.add_child(_foot)


func _exit_tree() -> void:
	super()
	Settings.save()


func _add_row(row: Array, y: float) -> void:
	var is_heading := row.size() == 1
	var label := UiArt.label(row[0] if is_heading else row[1], UiArt.GOLD if is_heading else UiArt.TEXT)
	label.position = Vector2(EDGE + (14.0 if is_heading else 30.0), y + 5.0)
	plate.add_child(label)
	if is_heading:
		return
	var control: Control = null
	if row[0] == &"interface_size":
		control = _size_choice()
	elif row.size() > 3:
		control = _slider(row[0], row[3], row[4])
	else:
		control = _switch(row[0])
	control.size = CONTROL_SIZE
	control.position = Vector2(WINDOW_SIZE.x - EDGE * 2.0 - CONTROL_SIZE.x, y)
	control.mouse_entered.connect(func() -> void: _foot.text = row[2])
	control.mouse_exited.connect(func() -> void: _foot.text = "")
	plate.add_child(control)


func _switch(id: StringName) -> ConsoleButton:
	var button := ConsoleButton.new()
	var show_state := func() -> void:
		button.text = "On" if Settings.is_on(id) else "Off"
		button.active = Settings.is_on(id)
	button.pressed.connect(func() -> void: Settings.change(id, not Settings.is_on(id)))
	_follow(button, show_state)
	return button


## Steps instead of a slider, which would move away under the cursor.
func _size_choice() -> ConsoleButton:
	var button := ConsoleButton.new()
	button.pressed.connect(func() -> void:
		var now := SIZES.find(snappedf(Settings.amount(&"interface_size"), 0.01))
		Settings.change(&"interface_size", SIZES[(now + 1) % SIZES.size()]))
	_follow(button, func() -> void:
		button.text = "%d%%" % roundi(Settings.amount(&"interface_size") * 100.0))
	return button


func _slider(id: StringName, lowest: float, highest: float) -> ConsoleSlider:
	var slider := ConsoleSlider.new()
	slider.lowest = lowest
	slider.highest = highest
	slider.moved.connect(func(value: float) -> void: Settings.change(id, value))
	_follow(slider, func() -> void: slider.value = Settings.amount(id))
	return slider


## Keep a control up to date for as long as it is there.
func _follow(control: Control, show_state: Callable) -> void:
	show_state.call()
	Settings.changed.connect(show_state)
	control.tree_exiting.connect(func() -> void: Settings.changed.disconnect(show_state))


## Every key belongs to the window while it is open.
func _input(event: InputEvent) -> void:
	if not event is InputEventKey or HandbookWindow.is_open():
		return
	get_viewport().set_input_as_handled()
	if not event.pressed or event.echo:
		return
	match (event as InputEventKey).keycode:
		KEY_ESCAPE, KEY_F10:
			close()
		KEY_F3:
			Settings.change(&"feed_on", not Settings.is_on(&"feed_on"))
		KEY_F4:
			if not (event as InputEventKey).alt_pressed:
				Settings.change(&"show_performance", not Settings.is_on(&"show_performance"))
		KEY_F1:
			HandbookWindow.open(get_tree(), "Settings")
