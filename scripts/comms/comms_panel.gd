## CommsPanel — somebody talks to the player: a small sheet with their picture that shows one
## short line at a time. Lines go by on their own, and a click goes on to the next. After the last
## one only the picture stays, and a click on that shows what was said lately.
## They chatter while the letters appear.
## It never pauses the game. Call say or add from anywhere; the HUD has one as HUD.comms.
class_name CommsPanel
extends FramedPanel

enum State { SILENT, TALKING, FOLDED, LOG }

const WIDTH: float = 400.0
const EDGE: float = 12.0
const PICTURE_SIZE := Vector2(52.0, 44.0)
const FOLDED_SIZE := Vector2(PICTURE_SIZE.x + 16.0, PICTURE_SIZE.y + 16.0)
const TEXT_X: float = EDGE * 2.0 + PICTURE_SIZE.x
const TEXT_Y: float = 30.0
const LETTERS_PER_SECOND: float = 55.0
## Seconds that a line stays once all of it is there: some for each line, and more per word.
const LINE_TIME: float = 1.4
const WORD_TIME: float = 0.25
## How many lines can be read again.
const LOG_LINES: int = 6

var _state: State = State.SILENT
## Notes that wait until the one before is over: [speaker, lines].
var _waiting: Array[Array] = []
var _speaker: Speaker = null
var _lines: PackedStringArray = []
## True while a note from add is being said.
var _is_news: bool = false
var _at: int = 0
var _shown_for: float = 0.0
## What was said, the newest last.
var _log: PackedStringArray = []

var _voice := CommsVoice.new()
var _picture: TextureRect = null
var _name: Label = null
var _text: Label = null
## A small arrow while there is more to come.
var _more: Control = null


func _init() -> void:
	super()
	is_slip = true
	# The player may listen while time stands still.
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	add_child(_voice)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_picture = TextureRect.new()
	_picture.texture_filter = UiArt.FILTER
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.size = PICTURE_SIZE
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_picture)
	_name = UiArt.label("", UiArt.TEXT_DIM, 1.5)
	_name.position = Vector2(TEXT_X, 9.0)
	add_child(_name)
	_text = UiArt.label("", UiArt.TEXT)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# So that a word doesn't jump to the next row while it is still being written.
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_text.position = Vector2(TEXT_X, TEXT_Y)
	add_child(_text)
	_more = Control.new()
	_more.size = Vector2(10.0, 6.0)
	_more.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_more.draw.connect(func() -> void:
		for row: int in range(3):
			_more.draw_rect(Rect2(row * 2.0, row * 2.0, 10.0 - row * 4.0, 2.0), UiArt.GOLD))
	add_child(_more)


## Let somebody say something, one line after the other. It takes the place of what is still being
## said. News that it cuts off goes on afterwards, from the line it was at.
func say(speaker: Speaker, lines: PackedStringArray) -> void:
	if lines.is_empty():
		return
	if _is_news and not is_quiet():
		_waiting.push_front([_speaker, _lines.slice(_at)])
	_talk(speaker, lines, false)


func _talk(speaker: Speaker, lines: PackedStringArray, is_news: bool) -> void:
	_speaker = speaker
	_is_news = is_news
	_picture.texture = UiArt.icon(speaker.icon)
	_name.text = speaker.display_name
	_lines = lines
	visible = true
	_voice.begin(speaker)
	_begin(0)
	_shown_for = -speaker.opening_time


## Let somebody say something once whoever talks now is done. All of it is said, however many wait.
func add(speaker: Speaker, lines: PackedStringArray) -> void:
	if lines.is_empty():
		return
	if is_quiet():
		_talk(speaker, lines, true)
	else:
		_waiting.append([speaker, lines])


## True once everything was said.
func is_quiet() -> bool:
	return _state != State.TALKING


## Stop what is being said.
func hush() -> void:
	if _state == State.TALKING:
		_finish()


func _process(delta: float) -> void:
	# A window covers it.
	if _state != State.TALKING or ModalWindow.is_any_open():
		return
	_shown_for += delta
	var letters := maxi(int(_shown_for * LETTERS_PER_SECOND), 0)
	var length := _text.text.length()
	_text.visible_characters = letters if letters < length else -1
	if _shown_for >= 0.0 and letters < length:
		_voice.chatter(_text.text[letters], delta)
	if _shown_for >= length / LETTERS_PER_SECOND + LINE_TIME + _text.text.split(" ").size() * WORD_TIME:
		_go_on()


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	match _state:
		State.TALKING:
			if _text.visible_characters >= 0:
				_shown_for = _text.text.length() / LETTERS_PER_SECOND
			else:
				_go_on()
		State.FOLDED:
			_show_log()
		State.LOG:
			_fold()


func _go_on() -> void:
	if _at + 1 < _lines.size():
		_begin(_at + 1)
	else:
		_finish()


func _finish() -> void:
	if _waiting.is_empty():
		_fold()
		return
	var next: Array = _waiting.pop_front()
	_talk(next[0], next[1], true)


func _begin(line: int) -> void:
	_state = State.TALKING
	_at = line
	_shown_for = 0.0
	_log.append(_lines[line])
	if _log.size() > LOG_LINES:
		_log.remove_at(0)
	# As high as the longest line needs, so that it keeps its size while somebody talks.
	var height := 0.0
	for text: String in _lines:
		height = maxf(height, _height_of(text))
	_unfold(_lines[line], height)
	_text.visible_characters = 0
	_more.visible = _at + 1 < _lines.size()
	_more.position = size - _more.size - Vector2(10.0, 8.0)


func _show_log() -> void:
	_state = State.LOG
	var text := "- " + "\n- ".join(_log)
	_unfold(text, _height_of(text))
	_text.visible_characters = -1
	_more.visible = false


func _unfold(text: String, height: float) -> void:
	_name.visible = true
	_text.visible = true
	_picture.position = Vector2(EDGE, 10.0)
	_text.text = text
	_text.size = Vector2(WIDTH - TEXT_X - EDGE, height)
	size = Vector2(WIDTH, maxf(TEXT_Y + height + 12.0, FOLDED_SIZE.y))


func _fold() -> void:
	_state = State.FOLDED
	_name.visible = false
	_text.visible = false
	_more.visible = false
	_picture.position = Vector2(8.0, 8.0)
	size = FOLDED_SIZE


func _height_of(text: String) -> float:
	_text.text = text
	_text.size = Vector2(WIDTH - TEXT_X - EDGE, 0.0)
	return _text.get_minimum_size().y
