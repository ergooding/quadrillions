## MainMenu — the first screen: continue the campaign or begin a new one, start a run on its
## own in one of the two modes or in debug mode, or quit.
extends Control

const PLATE_SIZE := Vector2(400.0, 570.0)
const PLATE_TOP: float = -217.0
const BUTTON_SIZE := Vector2(320.0, 46.0)

var _number: LineEdit = null
var _note: Label = null
## The campaign to continue, or null if there is none that can be read.
var _saved: Campaign = null


func _ready() -> void:
	MenuMusic.begin(get_tree())
	var back := ColorRect.new()
	back.color = UiArt.SCREEN
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)

	var title := UiArt.label("QUADRILLIONS", UiArt.GOLD, 8)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.anchor_right = 1.0
	title.anchor_top = 0.5
	title.anchor_bottom = 0.5
	title.offset_top = -337.0
	add_child(title)

	var plate := FramedPanel.new()
	plate.set_anchors_preset(Control.PRESET_CENTER)
	plate.offset_left = -PLATE_SIZE.x * 0.5
	plate.offset_right = PLATE_SIZE.x * 0.5
	plate.offset_top = PLATE_TOP
	plate.offset_bottom = PLATE_SIZE.y + PLATE_TOP
	plate.screens = [Rect2(16.0, 16.0, -16.0, -16.0)]
	add_child(plate)

	Campaign.current = null
	_saved = Campaign.load_saved()
	var resume := _add_button(plate, "Continue campaign", 36.0, _continue_campaign)
	resume.dimmed = _saved == null
	_add_button(plate, "New campaign", 90.0, _new_campaign)
	_add_button(plate, "Load game", 144.0, func() -> void: SavesWindow.open(get_tree()))
	_add_button(plate, "Exploration", 198.0, _start.bind(false, RunSetup.EXPLORATION_MISSION))
	_add_button(plate, "Waves", 252.0, _start.bind(false, RunSetup.SKIRMISH_MISSION))
	_add_button(plate, "Debug mode", 306.0, _start.bind(true, RunSetup.SKIRMISH_MISSION))

	var label := UiArt.label("Map number", UiArt.TEXT_DIM)
	label.position = Vector2(44.0, 372.0)
	plate.add_child(label)
	_number = LineEdit.new()
	_number.max_length = 6
	_number.position = Vector2(260.0, 366.0)
	_number.size = Vector2(100.0, 28.0)
	_number.add_theme_font_override("font", UiArt.font(2))
	_number.add_theme_font_size_override("font_size", UiArt.font(2).fixed_size)
	_number.text_submitted.connect(func(_text: String) -> void:
		_start(false, RunSetup.EXPLORATION_MISSION))
	plate.add_child(_number)
	_note = UiArt.label("Leave empty for a new map.", UiArt.TEXT_DIM)
	_note.position = Vector2(44.0, 400.0)
	plate.add_child(_note)

	# These two share a row.
	var half := Vector2((BUTTON_SIZE.x - 8.0) * 0.5, BUTTON_SIZE.y)
	_add_button(plate, "Handbook", 438.0, func() -> void: HandbookWindow.open(get_tree())).size = half
	var settings := _add_button(
		plate, "Settings", 438.0, func() -> void: SettingsWindow.open(get_tree()))
	settings.size = half
	settings.position.x += half.x + 8.0
	_add_button(plate, "Quit", 492.0, func() -> void: get_tree().quit())
	HandbookWindow.welcome.call_deferred(get_tree())


func _add_button(plate: Control, text: String, y: float, action: Callable) -> ConsoleButton:
	var button := ConsoleButton.new()
	button.text = text
	button.position = Vector2((PLATE_SIZE.x - BUTTON_SIZE.x) * 0.5, y)
	button.size = BUTTON_SIZE
	button.pressed.connect(action)
	plate.add_child(button)
	return button


func _continue_campaign() -> void:
	if _saved != null:
		GameRun.open_sector(get_tree())
	elif Campaign.has_saved():
		_say("The saved campaign can't be read.")
	else:
		_say("There is no campaign yet.")


## Start over in a new sector, but ask first if that would cost the player something.
func _new_campaign() -> void:
	var loss := ""
	if _saved != null and _saved.has_progress():
		loss = _saved.summary()
	elif _saved == null and Campaign.has_saved():
		loss = "There is a saved campaign, but it can't be read."
	if loss == "":
		_begin_new()
		return
	ConfirmWindow.ask(
		self, "Start a new campaign?",
		loss + " A new campaign replaces it for good.",
		"Replace it", "Keep it", _begin_new
	)


func _begin_new() -> void:
	Campaign.begin_new()
	GameRun.open_sector(get_tree())


func _say(problem: String) -> void:
	_note.text = problem
	_note.add_theme_color_override("font_color", UiArt.RED)


func _start(debug: bool, mission_path: String) -> void:
	var text := _number.text.strip_edges()
	if text != "" and (not text.is_valid_int() or text.to_int() <= 0):
		_say("A map number is 1 to 999999.")
		return
	GameRun.start(get_tree(), text.to_int(), debug, mission_path)
