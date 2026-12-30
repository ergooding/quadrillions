## UpdateSlip — tells beside the main menu that there is a newer version, and installs
## it on a click. Only there while Updates has something to say.
class_name UpdateSlip
extends FramedPanel

const SLIP_SIZE := Vector2(392.0, 136.0)
const GAP: float = 16.0
const BUTTON_SIZE := Vector2(172.0, 32.0)

## Its place, from the middle of the window. Set it before _ready.
var left: float = 0.0
var top: float = 0.0

var _title: Label = null
var _line: Label = null
var _go: ConsoleButton = null
var _news: ConsoleButton = null
var _bar: Control = null


func _ready() -> void:
	is_slip = true
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = left
	offset_right = left + SLIP_SIZE.x
	offset_top = top
	offset_bottom = top + SLIP_SIZE.y
	_title = UiArt.label("", UiArt.GOLD)
	_title.position = Vector2(GAP, 12.0)
	add_child(_title)
	_line = UiArt.label("", UiArt.TEXT)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.position = Vector2(GAP, 36.0)
	_line.size.x = SLIP_SIZE.x - GAP * 2.0
	add_child(_line)
	_bar = Control.new()
	_bar.position = Vector2(GAP, 66.0)
	_bar.size = Vector2(SLIP_SIZE.x - GAP * 2.0, 10.0)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.draw.connect(func() -> void:
		UiArt.draw_bar(_bar, Rect2(Vector2.ZERO, _bar.size), Updates.progress(), UiArt.GOLD))
	add_child(_bar)
	_go = _add_button(GAP, _on_go)
	_news = _add_button(SLIP_SIZE.x - GAP - BUTTON_SIZE.x, _on_news)
	Updates.changed.connect(_on_changed)
	_show_state()


func _process(_delta: float) -> void:
	if Updates.state == Updates.State.LOADING:
		_line.text = "Downloading, %d%%" % floori(Updates.progress() * 100.0)
		_bar.queue_redraw()


func _add_button(x: float, action: Callable) -> ConsoleButton:
	var button := ConsoleButton.new()
	button.position = Vector2(x, SLIP_SIZE.y - 12.0 - BUTTON_SIZE.y)
	button.size = BUTTON_SIZE
	button.pressed.connect(action)
	add_child(button)
	return button


## The player asked for the update and waited for it here, so it goes on by itself. During a run
## there is no slip, and the player says when.
func _on_changed() -> void:
	_show_state()
	if Updates.state == Updates.State.READY:
		Updates.restart()


func _show_state() -> void:
	var state: Updates.State = Updates.state
	visible = state != Updates.State.NONE
	if not visible:
		return
	_title.text = "Version %s is here" % Updates.release["version"]
	_bar.visible = state == Updates.State.LOADING
	_news.visible = state != Updates.State.UNPACKING
	_go.visible = state != Updates.State.UNPACKING
	_news.text = "What's new"
	match state:
		Updates.State.AVAILABLE:
			_line.text = "You have %s." % Updates.own_version()
			_go.text = "Update"
		Updates.State.LOADING:
			_go.text = "Cancel"
		Updates.State.UNPACKING:
			_line.text = "Unpacking. The game starts again when it is done."
		Updates.State.READY:
			_line.text = "It is ready."
			_go.text = "Restart now"
		Updates.State.FAILED:
			_line.text = Updates.problem
			_go.text = "Try again"
			_news.text = "Open page"
	_go.queue_redraw()
	_news.queue_redraw()


func _on_go() -> void:
	match Updates.state:
		Updates.State.AVAILABLE:
			ConfirmWindow.ask(
				get_parent(), "Update to %s?" % Updates.release["version"],
				"The game downloads %d MB, puts the new version in place of this one and starts "
				% ceili(Updates.release["size"] / 1000000.0)
				+ "again. You can play meanwhile. Your saved games stay, but a new version can't "
				+ "always open older ones.",
				"Update", "Not now", Updates.fetch)
		Updates.State.LOADING:
			Updates.cancel()
		Updates.State.READY:
			Updates.restart()
		Updates.State.FAILED:
			Updates.fetch()


func _on_news() -> void:
	OS.shell_open(Updates.release["page"])
