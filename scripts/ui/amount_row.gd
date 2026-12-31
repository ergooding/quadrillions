## AmountRow — icons with a number or word each, or only the word, in one line, such as what a world brings in.
## For what is paid during a run, use PriceRow.
class_name AmountRow
extends Control

const HEIGHT: float = 24.0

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


func clear() -> void:
	_entries.clear()
	queue_redraw()


func _draw() -> void:
	var x := 0.0
	for entry: Array in _entries:
		if entry[0] == "":
			x += UiArt.draw_text(self, entry[1], Vector2(x, 11.0 + UiArt.cap_height(2.0) * 0.5), entry[2]) + 12.0
			continue
		x = UiArt.draw_amount(self, Vector2(x, 0.0), entry[0], entry[1], entry[2]) + 12.0
