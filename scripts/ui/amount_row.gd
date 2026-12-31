## AmountRow — icons with a number or word each, or only the word, in one line, such as what a world brings in.
## For what is paid during a run, use PriceRow.
class_name AmountRow
extends Control

const HEIGHT: float = 24.0

const GAP: float = 12.0
const LINE: float = 24.0

## Go on in the next line where it ends, for one with a width.
var wraps: bool = false
var _entries: Array[Array] = []   # icon, text and color of each


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = UiArt.FILTER
	size.y = HEIGHT


## Amounts of resources, in the order in which they are always shown. Those there isn't
## enough of in the stock are red, if there is one.
static func of(amounts: Dictionary, prefix: String = "", stock: Variant = null) -> AmountRow:
	var result := AmountRow.new()
	for type: String in Economy.NAMES:
		if amounts.get(type, 0) != 0:
			var is_short: bool = stock != null and stock.get(type, 0) < amounts[type]
			result.add(type, prefix + str(amounts[type]), UiArt.RED if is_short else UiArt.TEXT)
	return result


func add(icon: String, text: String, color: Color = UiArt.TEXT) -> void:
	_entries.append([icon, text, color])
	queue_redraw()


## How high it is, which is more than a line if it wraps.
func height() -> float:
	return LINE if _places().is_empty() else _places().back().y + LINE


## Where each entry goes.
func _places() -> Array[Vector2]:
	var result: Array[Vector2] = []
	var at := Vector2.ZERO
	for entry: Array in _entries:
		var width := UiArt.text_width(entry[1]) + (0.0 if entry[0] == "" else UiArt.ICON_SIZE.x + 4.0)
		if wraps and at.x > 0.0 and at.x + width > size.x:
			at = Vector2(0.0, at.y + LINE)
		result.append(at)
		at.x += width + GAP
	return result


func clear() -> void:
	_entries.clear()
	queue_redraw()


func _draw() -> void:
	var places := _places()
	for i: int in range(_entries.size()):
		var entry: Array = _entries[i]
		if entry[0] == "":
			UiArt.draw_text(
				self, entry[1], places[i] + Vector2(0.0, 11.0 + UiArt.cap_height(2.0) * 0.5), entry[2])
		else:
			UiArt.draw_amount(self, places[i], entry[0], entry[1], entry[2])
