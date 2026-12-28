## MapPanel — shown while paused: which map this is, and buttons to start over on
## another one or on the map with a number the player types in, or to leave.
class_name MapPanel
extends FramedPanel

## The player wants to start over on the map with this seed, or on a new one if it is 0.
signal restart_requested(run_seed: int)
signal menu_requested

const PANEL_SIZE := Vector2(270.0, 148.0)

var _number: LineEdit = null


func _ready() -> void:
	size = PANEL_SIZE
	screens = [Rect2(10.0, 10.0, -10.0, -10.0)]
	if GameRun.setup.is_expedition:
		_show_expedition()
		return
	var title := UiArt.label("Map number", UiArt.TEXT_DIM)
	title.position = Vector2(20.0, 20.0)
	add_child(title)

	_number = LineEdit.new()
	_number.max_length = 6
	_number.text = str(Terrain.map.run_seed)
	_number.position = Vector2(138.0, 14.0)
	_number.size = Vector2(80.0, 28.0)
	_number.add_theme_font_override("font", UiArt.font(2))
	_number.add_theme_font_size_override("font_size", UiArt.font(2).fixed_size)
	_number.text_submitted.connect(func(_text: String) -> void: _start_typed())
	add_child(_number)

	_add_button("Start this map", 48.0, _start_typed)
	_add_button("Start a new map", 78.0, func() -> void: restart_requested.emit(0))
	_add_button("Main menu", 108.0, func() -> void: menu_requested.emit())


## The campaign decides on the map, so there is only the way out.
func _show_expedition() -> void:
	var lines: Array[String] = [
		GameRun.setup.title, GameRun.setup.world_type.display_name,
		"If you leave, it is saved." if Settings.is_on(&"autosave") else "Save it before you leave.",
	]
	for i: int in range(lines.size()):
		var label := UiArt.label(lines[i], UiArt.TEXT if i == 0 else UiArt.TEXT_DIM)
		label.position = Vector2(20.0, 18.0 + i * 24.0)
		add_child(label)
	_add_button("Back to the sector", 108.0, func() -> void: menu_requested.emit())


func _add_button(text: String, y: float, action: Callable) -> void:
	var button := ConsoleButton.new()
	button.text = text
	button.position = Vector2(18.0, y)
	button.size = Vector2(PANEL_SIZE.x - 36.0, 26.0)
	button.pressed.connect(action)
	add_child(button)


func _start_typed() -> void:
	var number := _number.text.to_int()
	if _number.text.is_valid_int() and number > 0:
		restart_requested.emit(number)
	else:
		_number.text = str(Terrain.map.run_seed)


## Clicking the map ends typing, so that keys go to the game again.
func _input(event: InputEvent) -> void:
	if (
		_number != null and event is InputEventMouseButton and event.pressed and _number.has_focus()
		and not _number.get_global_rect().has_point(event.position)
	):
		_number.release_focus()
