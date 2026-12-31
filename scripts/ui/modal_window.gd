## ModalWindow — a plate in the middle of the window, over everything else. Time stands still
## while it is open, and goes on afterwards if it did before. A click beside it closes it.
class_name ModalWindow
extends CanvasLayer

const EDGE: float = 14.0
const HEAD_HEIGHT: float = 52.0

## What everything in it belongs to.
var plate: FramedPanel = null
## Darkens what is behind it.
var shade: ColorRect = null

var _was_paused: bool = false

static var _open_count: int = 0


## Call from _ready. The plate gets smaller if the window of the game is.
func make_plate(plate_size: Vector2, title: String) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_was_paused = get_tree().paused
	get_tree().paused = true

	shade = ColorRect.new()
	shade.color = Color(0.0, 0.0, 0.0, 0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			close())
	add_child(shade)

	plate = FramedPanel.new()
	plate.set_anchors_preset(Control.PRESET_CENTER)
	var room := get_viewport().get_visible_rect().size - Vector2.ONE * 40.0
	var fitting := plate_size.min(room)
	plate.offset_left = -fitting.x * 0.5
	plate.offset_right = fitting.x * 0.5
	plate.offset_top = -fitting.y * 0.5
	plate.offset_bottom = fitting.y * 0.5
	add_child(plate)

	# As large as the names of things elsewhere, if the buttons leave room for that.
	var is_large := UiArt.text_width(title, 3.0) < fitting.x - 270.0
	var head := UiArt.label(title, UiArt.PRINT, 3.0 if is_large else 2.0)
	head.position = Vector2(EDGE + 4.0, 13.0 if is_large else 19.0)
	plate.add_child(head)
	add_right_button("Close", 0.0, close)


## True while one is open anywhere, so that time stands still because of it.
static func is_any_open() -> bool:
	return _open_count > 0


func _enter_tree() -> void:
	_open_count += 1


func _exit_tree() -> void:
	_open_count -= 1
	get_tree().paused = _was_paused


func close() -> void:
	queue_free()


## Close it because the player leaves the run. The next scene starts with time going on.
func leave() -> void:
	_was_paused = false
	close()


## A button in the head, counted from the left edge.
func add_button(text: String, x: float, action: Callable) -> ConsoleButton:
	var button := ConsoleButton.new()
	button.text = text
	button.position = Vector2(x, 13.0)
	button.size = Vector2(100.0, 30.0)
	button.pressed.connect(action)
	plate.add_child(button)
	return button


## The same, counted from the right edge.
func add_right_button(text: String, x: float, action: Callable) -> ConsoleButton:
	var button := add_button(text, 0.0, action)
	button.anchor_left = 1.0
	button.anchor_right = 1.0
	button.offset_left = -EDGE - 100.0 - x
	button.offset_right = -EDGE - x
	return button
