## PriceRow — shows a Price with icons: first what is paid, with red numbers for what the player
## is short of, and below it the supplies, the time and the upkeep.
class_name PriceRow
extends Control

## Scale of the letters for what is paid, and for the rest.
const BIG: float = 2.5
const SMALL: float = 2.0
const GAP: float = 14.0

var _price: Price = null
var _signature: String = ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = UiArt.FILTER


## Show a price, or nothing if it is null. The height follows from it.
func show_price(price: Price) -> void:
	_price = price
	visible = price != null and not price.is_empty()
	size.y = 0.0 if not visible else (
		(30.0 if not price.cost.is_empty() else 0.0) + (24.0 if _has_second_line() else 0.0)
	)
	_signature = ""


## How much room it takes from left to right.
func width() -> float:
	var first := 0.0
	for type: String in _price.resources():
		first += _entry_width(str(_price.cost[type]), BIG) + GAP
	var second := 0.0
	if _price.population > 0:
		second += _entry_width(str(_price.population), SMALL) + GAP
	if _price.time > 0.0:
		second += _entry_width("%ss" % UiArt.number(_price.time), SMALL) + GAP
	for type: String in _price.upkeep:
		second += _entry_width("-%d/min" % _price.upkeep[type], SMALL) + GAP
	return maxf(maxf(first, second) - GAP, 0.0)


static func _entry_width(text: String, letters: float) -> float:
	return UiArt.ICON_SIZE.x * letters * 0.5 + 4.0 + UiArt.text_width(text, letters)


func _process(_delta: float) -> void:
	# What the player can afford changes all the time.
	if _price != null and is_visible_in_tree() and _price.signature() != _signature:
		_signature = _price.signature()
		queue_redraw()


func _has_second_line() -> bool:
	return _price.population > 0 or _price.intelligence > 0 or _price.time > 0.0 or not _price.upkeep.is_empty()


func _draw() -> void:
	if _price == null:
		return
	var x := 0.0
	var y := 0.0
	for type: String in _price.resources():
		x = _draw_entry(Vector2(x, y), type, str(_price.cost[type]), BIG,
			UiArt.RED if _price.is_short_of(type) else UiArt.TEXT)
	if x > 0.0:
		y += 30.0
	x = 0.0
	if _price.population > 0:
		x = _draw_entry(Vector2(x, y), Economy.SUPPLIES, str(_price.population), SMALL,
			UiArt.RED if _price.is_short_of(Economy.SUPPLIES) else UiArt.TEXT)
	if _price.intelligence > 0:
		x = _draw_entry(Vector2(x, y), Economy.INTELLIGENCE, str(_price.intelligence), SMALL,
			UiArt.RED if _price.is_short_of(Economy.INTELLIGENCE) else UiArt.TEXT)
	if _price.time > 0.0:
		x = _draw_entry(Vector2(x, y), "time", "%ss" % UiArt.number(_price.time), SMALL, UiArt.TEXT)
	for type: String in _price.upkeep:
		x = _draw_entry(
			Vector2(x, y), type, "-%d/min" % _price.upkeep[type], SMALL, UiArt.YELLOW)


## An icon and a number. Returns where the next one goes.
func _draw_entry(at: Vector2, icon: String, text: String, letters: float, color: Color) -> float:
	return UiArt.draw_amount(self, at, icon, text, color, letters) + GAP
