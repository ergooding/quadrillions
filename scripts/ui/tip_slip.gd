## TipSlip — the tooltip of the HUD: a slip that is as large as the Tip it shows.
class_name TipSlip
extends FramedPanel

const EDGE: float = 12.0
const LEAST_WIDTH: float = 150.0
## Text and rows of facts wrap at these widths.
const MOST_TEXT: float = 330.0
const MOST_ROW: float = 400.0
const ROW: float = 24.0
const GAP: float = 14.0
const LETTERS: float = 2.0
const SMALL: float = 1.5

var tip: Tip = null
var _price: PriceRow = null
var _text: Label = null
## Where each fact goes, as [Fact, place].
var _places: Array[Array] = []


func _init() -> void:
	super()
	is_slip = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_price = PriceRow.new()
	add_child(_price)
	_text = UiArt.label("", UiArt.TEXT_DIM, SMALL)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_text)


## Show a tip, or nothing if it has no title.
func show_tip(what: Tip) -> void:
	tip = what
	visible = tip != null and tip.title != ""
	if not visible:
		return
	_price.show_price(tip.price)
	var inner := UiArt.text_width(tip.title)
	if tip.key != "":
		inner += GAP + UiArt.text_width(tip.key)
	if _price.visible:
		inner = maxf(inner, _price.width())
	var y := 34.0
	if _price.visible:
		_price.position = Vector2(EDGE, y)
		y += _price.size.y + 4.0
	_places.clear()
	for row: Array in tip.rows:
		var x := 0.0
		for fact: Tip.Fact in row:
			var width := _width_of(fact)
			if x > 0.0 and x + width > MOST_ROW:
				x = 0.0
				y += ROW
			_places.append([fact, Vector2(EDGE + x, y)])
			inner = maxf(inner, x + width)
			x += width + GAP
		y += ROW
	if not tip.rows.is_empty():
		y += 3.0
	_text.visible = tip.text != ""
	if _text.visible:
		inner = maxf(inner, minf(UiArt.text_width(tip.text, SMALL) + 2.0, MOST_TEXT))
		_text.text = tip.text
		_text.position = Vector2(EDGE, y)
		_text.size = Vector2(maxf(inner, LEAST_WIDTH - EDGE * 2.0), 0.0)
		y += _text.get_minimum_size().y + 4.0
	size = Vector2(ceilf(maxf(inner + EDGE * 2.0, LEAST_WIDTH)), y + 6.0)
	queue_redraw()


func _width_of(fact: Tip.Fact) -> float:
	var width := UiArt.text_width(fact.text, _letters_of(fact))
	if fact.icon != "":
		width += UiArt.ICON_SIZE.x + (4.0 if fact.text != "" else 0.0)
	return width


static func _letters_of(fact: Tip.Fact) -> float:
	return SMALL if fact.is_small else LETTERS


func _draw() -> void:
	super()
	if tip == null:
		return
	UiArt.draw_text(self, tip.title, Vector2(EDGE, 24.0), UiArt.TEXT)
	if tip.key != "":
		UiArt.draw_text(
			self, tip.key, Vector2(size.x - EDGE - UiArt.text_width(tip.key), 24.0), UiArt.GOLD)
	for place: Array in _places:
		var fact: Tip.Fact = place[0]
		var at: Vector2 = place[1]
		if fact.icon != "":
			var icon_size := Vector2(UiArt.ICON_SIZE)
			draw_texture_rect(UiArt.icon(fact.icon), Rect2(at, icon_size), false)
			at.x += icon_size.x + 4.0
		var letters := _letters_of(fact)
		UiArt.draw_text(
			self, fact.text, at + Vector2(0.0, 11.0 + roundf(UiArt.cap_height(letters) * 0.5)),
			fact.color, letters)
