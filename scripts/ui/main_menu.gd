## MainMenu — the first screen: go to the campaign, start a skirmish or one in debug mode, or
## quit.
extends Control

const PLATE_SIZE := Vector2(400.0, 408.0)
const BUTTON_SIZE := Vector2(320.0, 46.0)

var _number: LineEdit = null
var _note: Label = null


func _ready() -> void:
	var back := ColorRect.new()
	back.color = UiArt.SCREEN
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)

	var title := UiArt.label("QUADRILLIONS", UiArt.GOLD, 8)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.anchor_right = 1.0
	title.anchor_top = 0.5
	title.anchor_bottom = 0.5
	title.offset_top = -270.0
	add_child(title)

	var plate := FramedPanel.new()
	plate.set_anchors_preset(Control.PRESET_CENTER)
	plate.offset_left = -PLATE_SIZE.x * 0.5
	plate.offset_right = PLATE_SIZE.x * 0.5
	plate.offset_top = -120.0
	plate.offset_bottom = PLATE_SIZE.y - 120.0
	plate.screens = [Rect2(16.0, 16.0, -16.0, -16.0)]
	add_child(plate)

	Campaign.current = null
	_add_button(
		plate, "Continue campaign" if Campaign.has_saved() else "New campaign", 36.0,
		func() -> void: GameRun.open_sector(get_tree())
	)
	_add_button(plate, "Skirmish", 90.0, _start.bind(false))
	_add_button(plate, "Debug mode", 144.0, _start.bind(true))

	var label := UiArt.label("Map number", UiArt.TEXT_DIM)
	label.position = Vector2(44.0, 210.0)
	plate.add_child(label)
	_number = LineEdit.new()
	_number.max_length = 6
	_number.position = Vector2(260.0, 204.0)
	_number.size = Vector2(100.0, 28.0)
	_number.add_theme_font_override("font", UiArt.font(2))
	_number.add_theme_font_size_override("font_size", UiArt.font(2).fixed_size)
	_number.text_submitted.connect(func(_text: String) -> void: _start(false))
	plate.add_child(_number)
	_note = UiArt.label("Leave empty for a new map.", UiArt.TEXT_DIM)
	_note.position = Vector2(44.0, 238.0)
	plate.add_child(_note)

	_add_button(plate, "Handbook", 276.0, func() -> void: HandbookWindow.open(get_tree()))
	_add_button(plate, "Quit", 330.0, func() -> void: get_tree().quit())
	HandbookWindow.welcome.call_deferred(get_tree())


func _add_button(plate: Control, text: String, y: float, action: Callable) -> void:
	var button := ConsoleButton.new()
	button.text = text
	button.position = Vector2((PLATE_SIZE.x - BUTTON_SIZE.x) * 0.5, y)
	button.size = BUTTON_SIZE
	button.pressed.connect(action)
	plate.add_child(button)


func _start(debug: bool) -> void:
	var text := _number.text.strip_edges()
	if text != "" and (not text.is_valid_int() or text.to_int() <= 0):
		_note.text = "A map number is 1 to 999999."
		_note.add_theme_color_override("font_color", UiArt.RED)
		return
	GameRun.start(get_tree(), text.to_int(), debug)
