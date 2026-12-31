## ConsoleButton — a big molded key showing an icon, or text if it has no icon.
class_name ConsoleButton
extends BaseButton

var icon: Texture2D = null:
	set(value):
		icon = value
		queue_redraw()
var text: String = ""
## Printed small below the icon.
var word: String = ""
## What the key is made of.
var tone: Color = UiArt.KEY
## Shows the icon at half its size, for buttons in a bar.
var has_small_icon: bool = false
## Key shown in the corner.
var hotkey: String = ""
## Lights up its edge, for the command in use.
var active: bool = false:
	set(value):
		active = value
		queue_redraw()
## Grayed out but still clickable, so a click can explain what is missing.
var dimmed: bool = false:
	set(value):
		dimmed = value
		queue_redraw()

## Shows a padlock in place of the price, for what isn't unlocked yet.
var is_locked: bool = false:
	set(value):
		if value != is_locked:
			is_locked = value
			queue_redraw()

## Shown below the icon, or null.
var price: Price = null:
	set(value):
		var changed := ("" if value == null else value.signature()) != _price_signature
		price = value
		if changed:
			_price_signature = "" if value == null else value.signature()
			queue_redraw()
var _price_signature: String = ""

## Small lamps, for something with levels, of which so many are lit.
var _level: int = 0
var _levels: int = 0


func show_level(level: int, levels: int) -> void:
	if level != _level or levels != _levels:
		_level = level
		_levels = levels
		queue_redraw()


func _init() -> void:
	# With focus, Space would press the button again instead of pausing.
	focus_mode = Control.FOCUS_NONE
	texture_filter = UiArt.FILTER
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	button_down.connect(queue_redraw)
	button_up.connect(queue_redraw)


func is_down() -> bool:
	return active or get_draw_mode() == DRAW_PRESSED or get_draw_mode() == DRAW_HOVER_PRESSED


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var down := is_down()
	var top := UiArt.key_top(rect, down)
	var has_price := is_locked or price != null and not price.cost.is_empty()
	var ink := UiArt.PRINT_DIM if dimmed else UiArt.PRINT

	var color := tone.darkened(0.35) if dimmed else tone
	if is_hovered() and not dimmed:
		color = color.lightened(0.08)
	UiArt.draw_key(self, rect, color, down)

	if icon != null:
		var picture := UiArt.on_key(icon)
		var tint := Color(0.5, 0.5, 0.52) if dimmed else Color.WHITE
		var shown := picture.get_size() * (0.5 if has_small_icon else (0.75 if word != "" else 1.0))
		var at := (top.get_center() - shown * 0.5).floor()
		if has_price:
			at.y = top.position.y + 1.0
		elif word != "":
			at.y = top.position.y + 3.0
		# A key narrower than its icon shows the middle of it.
		var cut := maxf(ceilf((shown.x - top.size.x) * 0.5) + 1.0, 0.0)
		if cut > 0.0 and not has_small_icon:
			var part := Rect2(cut, 0.0, picture.get_width() - cut * 2.0, picture.get_height())
			draw_texture_rect_region(picture, Rect2(at + Vector2(cut, 0.0), part.size), part, tint)
		else:
			draw_texture_rect(picture, Rect2(at, shown), false, tint)
	if word != "":
		var letters := 1.25
		if UiArt.text_width(word, letters) > top.size.x - 2.0:
			letters = 1.0
		UiArt.draw_text(self, word, Vector2(
			roundf(top.get_center().x - UiArt.text_width(word, letters) * 0.5), top.end.y - 5.0),
			ink, letters)
	if is_locked:
		_draw_lock(top)
	elif has_price:
		_draw_price(top)
	if text != "":
		var letters := 2.0
		while letters > 1.25 and UiArt.text_width(text, letters) > top.size.x:
			letters -= 0.25
		UiArt.draw_text(self, text, Vector2(
			roundf(top.get_center().x - UiArt.text_width(text, letters) * 0.5),
			roundf(top.get_center().y + UiArt.cap_height(letters) * 0.5)),
			Color.WHITE if is_hovered() and not dimmed else ink, letters)
	if hotkey != "":
		var at := top.position + Vector2(3.0, 15.0)
		UiArt.draw_text(self, hotkey, at, ink)
	for i: int in range(_levels):
		UiArt.draw_lamp(self, Rect2(
			top.end.x - 1.0 - (_levels - i) * 9.0,
			top.position.y + 2.0 if has_price else top.end.y - 9.0, 7.0, 7.0), i < _level)
	if active:
		UiArt.draw_bevel(self, rect.grow(-1.0), UiArt.AMBER, UiArt.AMBER, 2.0)
	elif is_hovered():
		UiArt.draw_bevel(self, rect, UiArt.PRINT, UiArt.PRINT)


func _draw_lock(top: Rect2) -> void:
	var strip := Rect2(top.position.x, top.end.y - 19.0, top.size.x, 19.0)
	draw_rect(strip, UiArt.SCREEN)
	var lock := Vector2(UiArt.ICON_SIZE)
	draw_texture_rect(
		UiArt.icon("lock"), Rect2((strip.get_center() - lock * 0.5).floor(), lock), false)


## What it costs, on a small screen over the foot of the icon: in one row if that fits, or else
## the first resource above the others. Red for what the player is short of.
func _draw_price(on: Rect2) -> void:
	var types := price.resources()
	# From edge to edge, as the numbers need the room.
	on.position.x = 2.0
	on.size.x = size.x - 4.0
	var room := on.size.x - 2.0
	var rows: Array[Array] = [types]
	if types.size() > 1 and _price_width(types, 1.5) > room:
		rows = [types.slice(0, 1), types.slice(1)]
	var height := 19.0 if rows.size() == 1 else 26.0
	var strip := Rect2(on.position.x, on.end.y - height, on.size.x, height)
	draw_rect(strip, UiArt.SCREEN)
	for i: int in range(rows.size()):
		# As large as there is room for.
		var letters := 1.75 if types.size() == 1 else 1.5
		while letters > 1.0 and _price_width(rows[i], letters) > room:
			letters -= 0.25
		var x := roundf(strip.get_center().x - _price_width(rows[i], letters) * 0.5)
		var middle := roundf(strip.position.y + strip.size.y * (i + 0.5) / rows.size())
		for type: String in rows[i]:
			var icon_size := _price_icon(letters)
			draw_texture_rect(
				UiArt.icon(type), Rect2(Vector2(x, middle - icon_size.y * 0.5), icon_size), false)
			x += icon_size.x + 1.0
			x += 2.0 + UiArt.draw_text(
				self, str(price.cost[type]),
				Vector2(x, middle + UiArt.cap_height(letters) * 0.5),
				UiArt.RED if price.is_short_of(type) else UiArt.TEXT, letters)


func _price_icon(letters: float) -> Vector2:
	return Vector2(UiArt.ICON_SIZE) * (0.65 if letters > 1.5 else 0.42)


func _price_width(types: Array, letters: float) -> float:
	var width := 2.0 * (types.size() - 1)
	for type: String in types:
		width += _price_icon(letters).x + 1.0 + UiArt.text_width(str(price.cost[type]), letters)
	return width
