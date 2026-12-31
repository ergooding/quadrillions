## ConsoleButton — a raised button showing an icon, or text if it has no icon.
class_name ConsoleButton
extends BaseButton

var icon: Texture2D = null:
	set(value):
		icon = value
		queue_redraw()
var text: String = ""
## Shows the icon at half its size, for buttons in a bar.
var has_small_icon: bool = false
## Key shown in the corner.
var hotkey: String = ""
## Draws a gold frame, for the command in use.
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


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var down := active or get_draw_mode() == DRAW_PRESSED or get_draw_mode() == DRAW_HOVER_PRESSED
	var shift := Vector2.ONE if down else Vector2.ZERO
	var has_price := is_locked or price != null and not price.cost.is_empty()

	draw_rect(rect, UiArt.OUTLINE)
	UiArt.draw_stone(self, rect.grow(-1.0))
	if is_hovered() and not down:
		draw_rect(rect.grow(-1.0), Color(1.0, 0.9, 0.7, 0.14))
	if down:
		draw_rect(rect.grow(-1.0), Color(0.0, 0.0, 0.0, 0.25))
		UiArt.draw_bevel(self, rect.grow(-1.0), UiArt.METAL_DARK, UiArt.METAL_LIGHT)
		UiArt.draw_bevel(self, rect.grow(-2.0), UiArt.METAL_DARK, UiArt.METAL)
	else:
		UiArt.draw_bevel(self, rect.grow(-1.0), UiArt.METAL_LIGHT, UiArt.METAL_DARK)
		UiArt.draw_bevel(self, rect.grow(-2.0), UiArt.METAL_LIGHT.darkened(0.35), UiArt.METAL_DARK)

	if icon != null:
		var tint := Color(0.42, 0.42, 0.46) if dimmed else Color.WHITE
		var shown := icon.get_size() * (0.5 if has_small_icon else 1.0)
		var at := ((size - shown) * 0.5).floor()
		if has_price:
			at.y = 2.0
		at += shift
		# A button narrower than its icon shows the middle of it.
		var cut := maxf(ceilf((shown.x - size.x) * 0.5) + 3.0, 0.0)
		var part := Rect2(cut, 0.0, icon.get_width() - cut * 2.0, icon.get_height())
		if has_small_icon:
			draw_texture_rect(icon, Rect2(at, shown), false, tint)
		else:
			draw_texture_rect_region(icon, Rect2(at + Vector2(cut, 0.0), part.size), part, tint)
	if is_locked:
		_draw_lock(shift)
	elif has_price:
		_draw_price(shift)
	if text != "":
		var width := UiArt.text_width(text)
		var at := Vector2(floorf((size.x - width) * 0.5), floorf(size.y * 0.5) + 7.0) + shift
		var color := UiArt.GOLD if is_hovered() else UiArt.TEXT
		UiArt.draw_text(self, text, at, UiArt.TEXT_DIM if dimmed else color)
	if hotkey != "":
		# On a dark corner, so that it can be read over any picture.
		draw_rect(
			Rect2(Vector2(3.0, 3.0) + shift, Vector2(UiArt.text_width(hotkey) + 5.0, 19.0)),
			Color(UiArt.SCREEN, 0.75))
		UiArt.draw_text(self, hotkey, Vector2(6.0, 19.0) + shift, UiArt.TEXT_DIM if dimmed else UiArt.GOLD)
	for i: int in range(_levels):
		var lamp := Rect2(
			size.x - 8.0 - (_levels - i) * 9.0, 7.0 if has_price else size.y - 14.0, 7.0, 7.0)
		lamp.position += shift
		draw_rect(lamp, UiArt.OUTLINE)
		var lit := i < _level
		draw_rect(lamp.grow(-1.0), UiArt.GOLD.darkened(0.25) if lit else UiArt.METAL_DARK)
		draw_rect(Rect2(lamp.position + Vector2.ONE * 2.0, Vector2.ONE * 2.0),
			UiArt.GOLD.lightened(0.5) if lit else UiArt.METAL_LIGHT.darkened(0.3))
	if active:
		UiArt.draw_bevel(self, rect.grow(-1.0), UiArt.GOLD, UiArt.GOLD, 2.0)
	elif is_hovered():
		UiArt.draw_bevel(self, rect.grow(-1.0), UiArt.BRASS_LIGHT, UiArt.BRASS_LIGHT)


func _draw_lock(shift: Vector2) -> void:
	var strip := Rect2(Vector2(3.0, size.y - 22.0) + shift, Vector2(size.x - 6.0, 19.0))
	draw_rect(strip, UiArt.SCREEN)
	var lock := Vector2(UiArt.ICON_SIZE)
	draw_texture_rect(
		UiArt.icon("lock"), Rect2((strip.get_center() - lock * 0.5).floor(), lock), false)


## What it costs, on a dark strip over the foot of the icon: in one row if that fits, or else
## the first resource above the others. Red for what the player is short of.
func _draw_price(shift: Vector2) -> void:
	var types := price.resources()
	var room := size.x - 5.0
	var rows: Array[Array] = [types]
	if types.size() > 1 and _price_width(types, 1.5) > room:
		rows = [types.slice(0, 1), types.slice(1)]
	var top := size.y - (22.0 if rows.size() == 1 else 29.0)
	var strip := Rect2(Vector2(3.0, top) + shift, Vector2(size.x - 6.0, size.y - top - 3.0))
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
