## TelemetryView — what Telemetry measures, written over the game. F4 shows and hides it.
class_name TelemetryView
extends CanvasLayer

const WIDTH: float = 318.0
## Over the game and its interface, below the windows.
const LAYER: int = 30
const LINE: float = 17.0
const EDGE: float = 10.0
## Between the buttons at the top left and the minimap.
const AT := Vector2(8.0, 90.0)
## How many systems and parts of them it lists.
const SHOWN: int = 10
## Milliseconds that fill a bar: one frame at 60 per second.
const FULL: float = 16.7

var _sheet: Control = null


func _ready() -> void:
	name = "TelemetryView"
	layer = LAYER
	_sheet = Control.new()
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.texture_filter = UiArt.FILTER
	_sheet.position = AT
	_sheet.draw.connect(_draw_sheet)
	add_child(_sheet)
	Telemetry.measured.connect(_sheet.queue_redraw)
	Settings.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	visible = Settings.is_on(&"show_performance")


func _draw_sheet() -> void:
	var now := Telemetry.summary
	if now.is_empty():
		return
	var parts: Dictionary = now["parts"]
	var names := _names_of(parts)
	var counts: Dictionary = now["counts"]
	var height := (names.size() + ceili(counts.size() / 2.0) + 6) * LINE + EDGE * 2.0
	_sheet.draw_rect(Rect2(0.0, 0.0, WIDTH, height), Color(UiArt.SCREEN, 0.85))
	var y := EDGE + 12.0
	_write("%d fps, %.1f ms, worst %.1f" % [now["fps"], now["frame"], now["worst"]], y, _color(now["frame"]))
	y += LINE
	_row("Scripts", now["scripts"], y)
	y += LINE
	_row("Drawing, processor", now["draw"], y)
	y += LINE
	_row("Drawing, graphics card", now["gpu"], y)
	y += LINE * 1.5
	for part: StringName in names:
		# A part of the system above it.
		var is_inner := "/" in part
		_row("   " + String(part).get_slice("/", 1) if is_inner else String(part), parts[part], y)
		y += LINE
	y += LINE * 0.5
	var column := 0
	for what: String in counts:
		_write("%s %s" % [what, _short(counts[what])], y, UiArt.TEXT_DIM, EDGE + column * WIDTH * 0.5)
		column = 1 - column
		if column == 0:
			y += LINE


## Those that take the longest, each part below its system.
static func _names_of(parts: Dictionary) -> Array:
	var longest := parts.keys()
	longest.sort_custom(func(a: StringName, b: StringName) -> bool: return parts[a] > parts[b])
	longest = longest.slice(0, SHOWN)
	var result: Array = []
	for system: StringName in longest:
		if "/" in system:
			continue
		result.append(system)
		for part: StringName in longest:
			if part.begins_with(system + "/"):
				result.append(part)
	return result


func _row(what: String, time: float, y: float) -> void:
	_sheet.draw_rect(
		Rect2(0.0, y - 13.0, clampf(time / FULL, 0.0, 1.0) * WIDTH, LINE - 1.0),
		Color(_color(time), 0.25))
	_write(what, y, UiArt.TEXT)
	_write("%.2f" % time, y, _color(time), WIDTH - 60.0)


func _write(text: String, y: float, color: Color, x: float = EDGE) -> void:
	UiArt.draw_text(_sheet, text, Vector2(x, y), color)


static func _color(time: float) -> Color:
	if time > FULL:
		return UiArt.RED
	return UiArt.YELLOW if time > FULL * 0.3 else UiArt.GREEN


static func _short(number: int) -> String:
	if number >= 1000000:
		return "%.1fM" % (number / 1000000.0)
	return "%.1fk" % (number / 1000.0) if number >= 10000 else str(number)
