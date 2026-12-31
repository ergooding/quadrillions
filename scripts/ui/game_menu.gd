## GameMenu — the window behind the Menu button during a run: saved games, settings and the
## handbook, another map or the way out, and the keys one needs most. The HUD opens it and
## passes on what is asked for.
class_name GameMenu
extends ModalWindow

signal saves_requested
## Only if it has_lesson, and the player means it.
signal end_lesson_requested
## The player wants to start over on the map with this seed, or on a new one if it is 0.
signal restart_requested(run_seed: int)
## Back to the main menu, or to the sector.
signal leave_requested
## Quit the game. Whoever answers calls ask_to_exit if something would be lost.
signal exit_requested(menu: GameMenu)

const WINDOW_SIZE := Vector2(640.0, 476.0)
const LEFT_WIDTH: float = 252.0
const BUTTON_HEIGHT: float = 32.0
const ROW: float = 27.0
const KEYS: Array[Array] = [
	["Left click", "select"], ["Right click", "order"], ["Space", "pause"],
	["Esc", "back, menu"],
	["Arrows", "move the camera"], ["Ctrl+1", "keep a group"], ["1", "select it"],
	["F8", "idle worker"], ["Backspace", "Town Hall"], ["Enter", "last alert"],
	["Alt", "health, deposits"], ["Ctrl+Z", "undo building"], ["F9", "hide the mission"],
]

## True while the tutorial goes on. Set it before adding the window.
var has_lesson: bool = false

var _number: LineEdit = null
var _next_y: float = HEAD_HEIGHT + 12.0


func _ready() -> void:
	# Below the Handbook, like the other windows.
	layer = 40
	make_plate(WINDOW_SIZE, "Menu")
	plate.screens = [
		Rect2(EDGE, HEAD_HEIGHT, LEFT_WIDTH, -EDGE),
		Rect2(EDGE * 2.0 + LEFT_WIDTH, HEAD_HEIGHT, -EDGE, -EDGE),
	]
	_add_choice("Back to the game", close)
	_add_choice("Save or load  [F5]", func() -> void:
		saves_requested.emit()
		_step_aside_for(SavesWindow._open))
	_add_choice("Settings  [F10]", func() -> void:
		SettingsWindow.open(get_tree())
		_step_aside_for(SettingsWindow._open))
	_add_choice("Handbook  [F1]", func() -> void: HandbookWindow.open(get_tree()))
	if has_lesson:
		_add_choice("End the lessons", _ask_to_end_lesson)
	_next_y += 12.0
	if GameRun.setup.is_expedition:
		_add_line(GameRun.setup.title, UiArt.INK)
		_add_line(GameRun.setup.world_type.display_name)
		_add_line(
			"Leaving saves it." if Settings.is_on(&"autosave") else "Save before you leave.")
	else:
		_add_number()
		_add_choice("Start this map", _start_typed)
		_add_choice("Start a new map", _restart.bind(0))
	_next_y = WINDOW_SIZE.y - EDGE - BUTTON_HEIGHT * 2.0 - 16.0
	_add_choice("Back to the sector" if GameRun.setup.is_expedition else "Main menu", func() -> void:
		leave()
		leave_requested.emit())
	_add_choice("Exit to desktop", func() -> void: exit_requested.emit(self))

	var x := EDGE * 2.0 + LEFT_WIDTH + 16.0
	for i: int in range(KEYS.size()):
		var y := HEAD_HEIGHT + 18.0 + i * ROW
		var key := UiArt.label(KEYS[i][0], UiArt.INK)
		key.position = Vector2(x, y)
		plate.add_child(key)
		var action := UiArt.label(KEYS[i][1], UiArt.TEXT_DIM)
		action.position = Vector2(x + 132.0, y)
		plate.add_child(action)


func _add_choice(text: String, action: Callable) -> void:
	var button := add_button(text, EDGE + 12.0, action)
	button.position.y = _next_y
	button.size = Vector2(LEFT_WIDTH - 24.0, BUTTON_HEIGHT)
	_next_y += BUTTON_HEIGHT + 4.0


func _add_line(text: String, color: Color = UiArt.TEXT_DIM) -> void:
	var label := UiArt.label(text, color)
	label.position = Vector2(EDGE + 14.0, _next_y)
	plate.add_child(label)
	_next_y += 24.0


func _ask_to_end_lesson() -> void:
	_step_aside_for(ConfirmWindow.ask(
		get_parent(), "End the lessons?",
		"The quartermaster stops explaining for the rest of this world. The world and its goal stay the same.",
		"End them", "Go on with them", func() -> void:
			end_lesson_requested.emit()
			close()))


## Ask before the game quits, because of what the player would lose.
func ask_to_exit(lost: String) -> void:
	_step_aside_for(ConfirmWindow.ask(
		get_parent(), "Exit to desktop?", lost, "Exit", "Stay",
		func() -> void: get_tree().quit()))


## Which map this is. Another number can be typed in.
func _add_number() -> void:
	var title := UiArt.label("Map number", UiArt.TEXT_DIM)
	title.position = Vector2(EDGE + 14.0, _next_y + 5.0)
	plate.add_child(title)
	_number = LineEdit.new()
	_number.max_length = 6
	_number.text = str(Terrain.map.run_seed)
	_number.position = Vector2(EDGE + LEFT_WIDTH - 104.0, _next_y)
	_number.size = Vector2(92.0, 30.0)
	_number.add_theme_font_override("font", UiArt.font(2))
	_number.add_theme_font_size_override("font_size", UiArt.font(2).fixed_size)
	_number.text_submitted.connect(func(_text: String) -> void: _start_typed())
	plate.add_child(_number)
	_next_y += 36.0


func _start_typed() -> void:
	var number := _number.text.to_int()
	if _number.text.is_valid_int() and number > 0:
		_restart(number)
	else:
		_number.text = str(Terrain.map.run_seed)


func _restart(run_seed: int) -> void:
	leave()
	restart_requested.emit(run_seed)


## Two windows on top of each other are hard to read, so this one comes back afterwards.
func _step_aside_for(window: ModalWindow) -> void:
	if window != null:
		visible = false
		window.tree_exited.connect(show)


## Every key belongs to the window while it is open, except for what is typed into it.
func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or HandbookWindow.is_open():
		return
	var key := event as InputEventKey
	if _number != null and _number.has_focus() and key.keycode != KEY_ESCAPE:
		return
	get_viewport().set_input_as_handled()
	if not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_ESCAPE:
			close()
		KEY_F1:
			HandbookWindow.open(get_tree())
		KEY_F5:
			saves_requested.emit()
			_step_aside_for(SavesWindow._open)
		KEY_F10:
			SettingsWindow.open(get_tree())
			_step_aside_for(SettingsWindow._open)
