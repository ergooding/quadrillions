## SettingsWindow — everything in Settings, with what each does. It takes effect at once, and
## the world behind the window isn't darkened, so the player sees what it does. Each heading in
## ROWS is a page.
class_name SettingsWindow
extends ModalWindow

const WINDOW_SIZE := Vector2(680.0, 446.0)
const ROW: float = 26.0
const TAB_HEIGHT: float = 28.0
## What the size of the interface can be, in the order of clicks.
const SIZES: Array[float] = [1.0, 0.9, 0.8, 0.7, 0.6]
const CONTROL_SIZE := Vector2(200.0, 24.0)
## For a list of choices, which are words.
const CHOICE_WIDTH: float = 320.0
const AIM_HELP: String = "What new ones aim at. Each tower can still be told otherwise with T."

## The name of a page alone, or an id in Settings, its name, what it does, and for a slider its
## lowest and highest value, or the names to choose from.
const ROWS: Array[Array] = [
	["Drone feed"],
	[&"feed_on", "Drone feed (F3)", "The game as a drone sends it to an old television."],
	[&"feed_strength", "Strength", "How much of the effect there is.", 0.0, 1.0],
	[&"feed_interference", "Interference", "Snow, echoes and torn lines, as with a bad antenna.", 0.0, 1.0],
	[&"feed_glow", "Glow", "Bright things shine into what is around them.", 0.0, 1.0],
	[&"feed_afterimage", "Afterimage", "What moves leaves a short trail, as the tube fades slowly.", 0.0, 1.0],
	[&"feed_softness", "Softness", "How little detail the tape kept.", 0.0, 1.0],
	[&"feed_glass", "Glass", "The bowed rim of the tube. Near it, shapes and colors warp.", 0.0, 1.0],
	[&"feed_blasts", "Explosions", "How much explosions near the camera upset the picture.", 0.0, 1.0],
	[&"camera_sway", "Camera wobble", "It swings like a drone each time it has moved, and big explosions rattle it.", 0.0, 1.0],
	[&"feed_readout", "Camera readout", "Clock, heading and height, written into the picture."],
	[&"feed_over_interface", "Over the interface", "Off keeps buttons and text sharp, and only the world looks like that."],
	["Sound"],
	[&"sound_volume", "Volume", "Everything there is to hear.", 0.0, 1.0],
	[&"sound_music", "Music", "In the menu, and in a run, where it follows the fight.", 0.0, 1.0],
	[&"sound_alerts", "Alerts", "The signals for an attack, a loss, a fire or a new wave.", 0.0, 1.0],
	[&"sound_comms", "Quartermaster", "The chatter while a message is written, and the sound before it.", 0.0, 1.0],
	[&"sound_direct", "Direct feed", "You hear what you select from up close, and the rest of the battle only faintly."],
	["Microphone"],
	[&"sound_microphone", "Drone microphone", "How tinny the battle sounds, and how much of it gets lost as you zoom out.", 0.0, 1.0],
	[&"sound_crackle", "Crackle", "How loud the snaps of the antenna are.", 0.0, 1.0],
	[&"sound_crackle_often", "Crackle: how often", "How many snaps there are while it is quiet.", 0.0, 1.0],
	[&"sound_crackle_fight", "Crackle: in a fight", "How many more there are when the battle is loud.", 0.0, 1.0],
	[&"sound_overdrive", "Overdrive", "How much loud sounds break up, as in a radio that is turned up too far.", 0.0, 1.0],
	[&"sound_hiss", "Hiss", "The steady noise behind it all.", 0.0, 1.0],
	["Game"],
	[&"autosave", "Autosave", "Saves the run every five minutes, and when you leave it."],
	[&"full_screen", "Full screen", "Fill the whole screen."],
	[&"interface_size", "Interface size", "Smaller panels and letters leave more of the map open."],
	[&"edge_panning", "Move at the edges", "The camera moves while the cursor is at an edge of the window."],
	[&"pan_speed", "Camera speed", "For the arrow keys and the edges of the window.", 0.25, 2.5],
	[&"check_updates", "Look for updates", "Asks GitHub for a newer version when the game starts, and tells you in the main menu."],
	["Towers"],
	[&"aim_tower", "Gun Tower", AIM_HELP, TowerSystem.AIM_NAMES],
	[&"aim_scatter_tower", "Scatter Tower", AIM_HELP, TowerSystem.AIM_NAMES],
	[&"aim_mortar", "Mortar", AIM_HELP, TowerSystem.AIM_NAMES],
	[&"aim_gazer", "Gazer", AIM_HELP, TowerSystem.AIM_NAMES],
	["Records"],
	[&"show_performance", "Show performance (F4)", "What takes how much of the time of every frame."],
	[&"record_performance", "Record performance", "Writes it into the folder telemetry of the game, for every run. It stays on this computer."],
	[&"record_fights", "Record fights", "Who fought whom and where, for balancing. At most 100 MB, the oldest runs go first. It stays on this computer."],
]

static var _open: SettingsWindow = null

var _foot: Label = null
## A Control with the rows of each page, and the button that shows it.
var _pages: Array[Control] = []
var _tabs: Array[ConsoleButton] = []

## The page that was open last.
static var _last_page: int = 0


static func open(tree: SceneTree) -> void:
	if not is_open():
		_open = SettingsWindow.new()
		tree.root.add_child(_open)


static func is_open() -> bool:
	return is_instance_valid(_open) and not _open.is_queued_for_deletion()


## True while the player looks at the page of this name.
static func is_showing(page: String) -> bool:
	return is_open() and _open._tabs[_last_page].text == page


func _ready() -> void:
	# Below the Handbook, like the other windows.
	layer = 40
	make_plate(WINDOW_SIZE, "Settings")
	shade.color.a = 0.0
	plate.screens = [Rect2(EDGE, HEAD_HEIGHT + TAB_HEIGHT + 6.0, -EDGE, -EDGE)]
	var defaults := add_right_button("Defaults", 106.0, Settings.reset)
	defaults.offset_left -= 16.0
	var top := HEAD_HEIGHT + TAB_HEIGHT + 16.0
	var y := top
	var longest := top
	for row: Array in ROWS:
		if row.size() == 1:
			_add_page(row[0])
			y = top
			continue
		_add_row(row, y)
		y += ROW
		longest = maxf(longest, y)
	_foot = UiArt.label("", UiArt.TEXT_DIM)
	_foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_foot.size.x = WINDOW_SIZE.x - (EDGE + 14.0) * 2.0
	_foot.position = Vector2(EDGE + 14.0, longest + 10.0)
	plate.add_child(_foot)
	var width := (WINDOW_SIZE.x - EDGE * 2.0) / _tabs.size()
	for i: int in range(_tabs.size()):
		_tabs[i].position = Vector2(EDGE + i * width, HEAD_HEIGHT)
		_tabs[i].size = Vector2(width - 4.0, TAB_HEIGHT)
	_show_page(mini(_last_page, _pages.size() - 1))


func _exit_tree() -> void:
	super()
	Settings.save()


func _add_page(title: String) -> void:
	var page := Control.new()
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(page)
	var tab := ConsoleButton.new()
	tab.text = title
	tab.pressed.connect(_show_page.bind(_pages.size()))
	plate.add_child(tab)
	_pages.append(page)
	_tabs.append(tab)


func _show_page(number: int) -> void:
	_last_page = number
	_foot.text = ""
	for i: int in range(_pages.size()):
		_pages[i].visible = i == number
		_tabs[i].active = i == number


## Add a row to the last page.
func _add_row(row: Array, y: float) -> void:
	var label := UiArt.label(row[1], UiArt.TEXT)
	label.position = Vector2(EDGE + 14.0, y + 5.0)
	_pages.back().add_child(label)
	var control: Control = null
	if row[0] == &"interface_size":
		control = _size_choice()
	elif row.size() == 4:
		control = _choice(row[0], row[3])
	elif row.size() > 4:
		control = _slider(row[0], row[3], row[4])
	else:
		control = _switch(row[0])
	control.size = CONTROL_SIZE if row.size() != 4 else Vector2(CHOICE_WIDTH, CONTROL_SIZE.y)
	control.position = Vector2(WINDOW_SIZE.x - EDGE * 2.0 - control.size.x, y)
	control.mouse_entered.connect(func() -> void: _foot.text = row[2])
	control.mouse_exited.connect(func() -> void: _foot.text = "")
	_pages.back().add_child(control)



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


## A click goes on to the next of these names.
func _choice(id: StringName, names: Array[String]) -> ConsoleButton:
	var button := ConsoleButton.new()
	button.pressed.connect(func() -> void:
		Settings.change(id, (Settings.choice(id) + 1) % names.size()))
	_follow(button, func() -> void:
		var picked := names[clampi(Settings.choice(id), 0, names.size() - 1)]
		button.text = picked.left(1).to_upper() + picked.substr(1))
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
