## TutorialPanel — a note of the quartermaster on the map: what they have to say, and below
## that what to do in plain words. show_step shows one, and follow keeps up with a Tutorial.
class_name TutorialPanel
extends FramedPanel

## The step that shows points at a building or unit, or at nothing (null).
signal pointed(at: EntityData)

const WIDTH: float = 400.0
const EDGE: float = 12.0
const PICTURE_SIZE := Vector2(52.0, 44.0)
const BUTTON_HEIGHT: float = 28.0

var _tutorial: Tutorial = null
var _picture: TextureRect = null
var _title: Label = null
var _place: Label = null
var _words: Label = null
var _task: Label = null
var _end: ConsoleButton = null
var _go_on: ConsoleButton = null


func _init() -> void:
	super()
	is_slip = true
	size.x = WIDTH
	_picture = TextureRect.new()
	_picture.texture = UiArt.icon("quartermaster")
	_picture.texture_filter = UiArt.FILTER
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.position = Vector2(EDGE, 10.0)
	_picture.size = PICTURE_SIZE
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_picture)
	_title = _add_label(UiArt.GOLD, 2.0)
	_title.position = Vector2(EDGE * 2.0 + PICTURE_SIZE.x, 10.0)
	_place = _add_label(UiArt.TEXT_DIM, 1.5)
	_place.position.y = 12.0
	var speaker := _add_label(UiArt.TEXT_DIM, 1.5)
	speaker.position = Vector2(EDGE * 2.0 + PICTURE_SIZE.x, 34.0)
	speaker.text = "The quartermaster"
	_words = _add_label(UiArt.TEXT, 1.5)
	_task = _add_label(UiArt.GOLD, 1.5)
	for label: Label in [_words, _task]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.position.x = EDGE
		label.size.x = WIDTH - EDGE * 2.0
	_end = _add_button("End the lesson", 150.0, _ask_to_end)
	_end.position.x = EDGE
	_go_on = _add_button("Go on", 100.0, func() -> void: _tutorial.go_on())
	_go_on.position.x = WIDTH - EDGE - _go_on.size.x


## Show a step that has no Tutorial running, such as the one about landing.
func show_step(step: TutorialStep, place: String = "") -> void:
	_title.text = step.title
	_place.text = place
	_place.position.x = WIDTH - EDGE - UiArt.text_width(place, 1.5)
	_words.text = step.words
	_task.text = step.task
	_arrange()


## Keep up with a tutorial until it is over.
func follow(tutorial: Tutorial) -> void:
	_tutorial = tutorial
	tutorial.changed.connect(_refresh)
	_refresh()


func _process(_delta: float) -> void:
	if _tutorial != null and not _tutorial.is_over:
		_show_task()


func _refresh() -> void:
	if _tutorial.is_over:
		pointed.emit(null)
		queue_free()
		return
	var step := _tutorial.step()
	show_step(step, _tutorial.place())
	_words.text = _tutorial.fill_in(step.words)
	_go_on.active = _tutorial.is_step_done
	_show_task()
	_arrange()
	pointed.emit(null if _tutorial.is_step_done else step.points_to)


func _show_task() -> void:
	var step := _tutorial.step()
	var text := _tutorial.fill_in(step.task)
	var progress := step.check.progress(_tutorial) if step.check != null else ""
	if _tutorial.is_step_done:
		text = "Done: " + text
	elif progress != "":
		text += " (%s)" % progress
	if _task.text != text:
		_task.text = text
		_task.add_theme_color_override(
			"font_color", UiArt.GREEN if _tutorial.is_step_done else UiArt.GOLD)
		_arrange()


func _ask_to_end() -> void:
	ConfirmWindow.ask(
		self, "End the lesson?",
		"The quartermaster stops explaining for the rest of this world. The world itself and its goal stay the same.",
		"End it", "Go on with it", _tutorial.end)


## Everything below each other, and the panel as high as that.
func _arrange() -> void:
	var y := 60.0
	for label: Label in [_words, _task]:
		label.size.y = 0.0
		label.position.y = y
		y += label.get_minimum_size().y + 8.0
	_end.visible = _tutorial != null
	_go_on.visible = _tutorial != null and _tutorial.can_go_on()
	if _end.visible:
		_end.position.y = y
		_go_on.position.y = y
		y += BUTTON_HEIGHT + 4.0
	size.y = y + 6.0


func _add_label(color: Color, letters: float) -> Label:
	var label := UiArt.label("", color, letters)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


func _add_button(text: String, width: float, action: Callable) -> ConsoleButton:
	var button := ConsoleButton.new()
	button.text = text
	button.size = Vector2(width, BUTTON_HEIGHT)
	button.pressed.connect(action)
	add_child(button)
	return button
