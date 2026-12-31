## DebugPanel — the buttons of debug mode, below the top bar on the right.
class_name DebugPanel
extends FramedPanel

signal place_pressed
signal clear_emitters_pressed
signal batch_pressed(count: int)
signal waves_pressed
signal instant_pressed
signal free_pressed
signal open_pressed
signal fog_pressed
signal doctrines_pressed
signal clear_enemies_pressed

const WIDTH: float = 284.0
const EDGE: float = 18.0
const ROW: float = 30.0
const RATES: Array[float] = [0.5, 1.0, 2.0, 5.0, 10.0, 20.0]
const BATCHES: Array[int] = [10, 25, 50, 100, 200, 500, 1000, 2000, 3000, 5000]

## Set before add_child.
var enemy_types: Array[EnemyData] = []

var _enemy: int = 0
var _rate: int = 1
var _batch: int = 2
var _next_y: float = 18.0
var _place_button: ConsoleButton = null
var _waves_button: ConsoleButton = null
var _instant_button: ConsoleButton = null
var _free_button: ConsoleButton = null
var _open_button: ConsoleButton = null
var _fog_button: ConsoleButton = null
var _doctrines_button: ConsoleButton = null


func _ready() -> void:
	screens = [Rect2(10.0, 10.0, -10.0, -10.0)]
	var title := UiArt.label("Debug mode", UiArt.INK)
	title.position = Vector2(EDGE + 2.0, _next_y)
	add_child(title)
	_next_y += 26.0

	# With one type there is nothing to choose.
	if enemy_types.size() > 1:
		_add_choice("Enemy", enemy_types.size(), _enemy, func(i: int) -> String:
			_enemy = i
			return enemy_types[i].display_name)
	_add_choice("Rate", RATES.size(), _rate, func(i: int) -> String:
		_rate = i
		return DebugMode.rate_text(RATES[i]))
	_place_button = _add_button("Place emitters", func() -> void: place_pressed.emit())
	_add_button("Remove all emitters", func() -> void: clear_emitters_pressed.emit())
	_next_y += 8.0
	_add_choice("Batch", BATCHES.size(), _batch, func(i: int) -> String:
		_batch = i
		return str(BATCHES[i]))
	_add_button("Send batch", func() -> void: batch_pressed.emit(BATCHES[_batch]))
	_next_y += 8.0
	_waves_button = _add_button("", func() -> void: waves_pressed.emit())
	set_waves(false)
	_instant_button = _add_button("", func() -> void: instant_pressed.emit())
	set_instant(true)
	_free_button = _add_button("", func() -> void: free_pressed.emit())
	set_free(true)
	_open_button = _add_button("", func() -> void: open_pressed.emit())
	set_open(true)
	_fog_button = _add_button("", func() -> void: fog_pressed.emit())
	set_fog(false)
	_doctrines_button = _add_button("", func() -> void: doctrines_pressed.emit())
	set_doctrines(0)
	_add_button("Clear enemies", func() -> void: clear_enemies_pressed.emit())

	anchor_left = 1.0
	anchor_right = 1.0
	offset_left = -WIDTH - HUD.EDGE
	offset_right = -HUD.EDGE
	offset_top = HUD.TOP_HEIGHT + 6.0
	offset_bottom = offset_top + _next_y + 14.0


## The type that new emitters send.
func enemy() -> EnemyData:
	return enemy_types[_enemy]


## Enemies per second for new emitters.
func rate() -> float:
	return RATES[_rate]


func set_placing(placing: bool) -> void:
	_place_button.active = placing


func set_waves(on: bool) -> void:
	_waves_button.text = "Waves: on" if on else "Waves: off"
	_waves_button.queue_redraw()


func set_instant(on: bool) -> void:
	_instant_button.text = "Instant building: on" if on else "Instant building: off"
	_instant_button.queue_redraw()


func set_free(on: bool) -> void:
	_free_button.text = "Everything free: on" if on else "Everything free: off"
	_free_button.queue_redraw()


func set_open(on: bool) -> void:
	_open_button.text = "All unlocked: on" if on else "All unlocked: off"
	_open_button.queue_redraw()


func set_fog(on: bool) -> void:
	_fog_button.text = "Fog of war: on" if on else "Fog of war: off"
	_fog_button.queue_redraw()


func set_doctrines(count: int) -> void:
	_doctrines_button.text = "Doctrines: %s" % (str(count) if count > 0 else "none")
	_doctrines_button.queue_redraw()


func _add_button(text: String, action: Callable) -> ConsoleButton:
	var button := _make_button(text, EDGE, WIDTH - EDGE * 2.0, action)
	_next_y += ROW
	return button


## A row with a value and buttons for the one before and after it. pick takes the
## number of a value and returns its text.
func _add_choice(text: String, count: int, chosen: int, pick: Callable) -> void:
	var name_label := UiArt.label(text, UiArt.TEXT_DIM)
	name_label.position = Vector2(EDGE + 2.0, _next_y + 4.0)
	add_child(name_label)
	var value := UiArt.label(pick.call(chosen))
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.position = Vector2(WIDTH - EDGE - 126.0, _next_y + 4.0)
	value.size.x = 98.0
	add_child(value)
	# An array, because a lambda gets a copy of a plain number.
	var current: Array[int] = [chosen]
	var step := func(by: int) -> void:
		current[0] = clampi(current[0] + by, 0, count - 1)
		value.text = pick.call(current[0])
	_make_button("-", WIDTH - EDGE - 154.0, 28.0, step.bind(-1))
	_make_button("+", WIDTH - EDGE - 28.0, 28.0, step.bind(1))
	_next_y += ROW


func _make_button(text: String, x: float, width: float, action: Callable) -> ConsoleButton:
	var button := ConsoleButton.new()
	button.text = text
	button.position = Vector2(x, _next_y)
	button.size = Vector2(width, 26.0)
	button.pressed.connect(action)
	add_child(button)
	return button
