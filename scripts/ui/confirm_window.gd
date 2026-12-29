## ConfirmWindow — asks before something that can't be taken back. Only its button does it:
## Esc, Close and a click beside the window all leave things as they are.
class_name ConfirmWindow
extends ModalWindow

const BUTTON_HEIGHT: float = 40.0

## Set it before _ready to make room for more.
var window_size := Vector2(560.0, 232.0)

var _title: String = ""
var _text: String = ""
var _yes: String = ""
var _no: String = ""
var _action: Callable


## Ask over a screen, and call the action if the player agrees.
static func ask(
	screen: Node, title: String, text: String, yes: String, no: String, action: Callable
) -> ConfirmWindow:
	var window := ConfirmWindow.new()
	window._title = title
	window._text = text
	window._yes = yes
	window._no = no
	window._action = action
	screen.add_child(window)
	return window


func _ready() -> void:
	# Below the Handbook, like the other windows.
	layer = 40
	make_plate(window_size, _title)
	plate.screens = [Rect2(EDGE, HEAD_HEIGHT, -EDGE, -EDGE * 2.0 - BUTTON_HEIGHT)]
	var label := UiArt.label(_text)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.position = Vector2(EDGE + 14.0, HEAD_HEIGHT + 14.0)
	label.size.x = window_size.x - (EDGE + 14.0) * 2.0
	plate.add_child(label)

	var width := (window_size.x - EDGE * 3.0) * 0.5
	_add_choice(_no, EDGE, width, close)
	_add_choice(_yes, EDGE * 2.0 + width, width, func() -> void:
		close()
		_action.call())


func _add_choice(text: String, x: float, width: float, action: Callable) -> void:
	var button := add_button(text, x, action)
	button.position.y = window_size.y - EDGE - BUTTON_HEIGHT
	button.size = Vector2(width, BUTTON_HEIGHT)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("build_cancel") and event is InputEventKey:
		get_viewport().set_input_as_handled()
		close()
