## ConsoleButton — a raised button showing an icon, or text if it has no icon.
class_name ConsoleButton
extends BaseButton

var icon: Texture2D = null:
	set(value):
		icon = value
		queue_redraw()
var text: String = ""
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

## Small lamps along the bottom, for something with levels, of which so many are lit.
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
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	button_down.connect(queue_redraw)
	button_up.connect(queue_redraw)


func _draw() -> void:
	var p := float(UiArt.PIXEL)
	var rect := Rect2(Vector2.ZERO, size)
	var down := active or get_draw_mode() == DRAW_PRESSED or get_draw_mode() == DRAW_HOVER_PRESSED
	var shift := Vector2(p, p) if down else Vector2.ZERO

	draw_rect(rect, UiArt.OUTLINE)
	draw_texture_rect(UiArt.metal(), rect.grow(-p), true)
	if is_hovered() and not down:
		draw_rect(rect.grow(-p), Color(1.0, 1.0, 1.0, 0.10))
	if down:
		UiArt.draw_bevel(self, rect.grow(-p), UiArt.METAL_DARK, UiArt.METAL_LIGHT)
	else:
		UiArt.draw_bevel(self, rect.grow(-p), UiArt.METAL_LIGHT, UiArt.METAL_DARK)

	if icon != null:
		var tint := Color(0.42, 0.42, 0.46) if dimmed else Color.WHITE
		draw_texture(icon, ((size - icon.get_size()) * 0.5).floor() + shift, tint)
	if text != "":
		var font := UiArt.font(2)
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font.fixed_size).x
		var at := Vector2(floorf((size.x - width) * 0.5), floorf(size.y * 0.5) + 7.0) + shift
		var color := UiArt.GOLD if is_hovered() else UiArt.TEXT
		_draw_text(text, at, UiArt.TEXT_DIM if dimmed else color)
	if hotkey != "":
		_draw_text(hotkey, Vector2(p * 3.0, p * 10.0) + shift, UiArt.TEXT_DIM if dimmed else UiArt.GOLD)
	for i: int in range(_levels):
		var lamp := Rect2(size.x - p * 3.0 - (_levels - i) * p * 4.0, size.y - p * 6.0, p * 3.0, p * 3.0)
		draw_rect(Rect2(lamp.position + shift, lamp.size).grow(p * 0.5), UiArt.OUTLINE)
		draw_rect(Rect2(lamp.position + shift, lamp.size), UiArt.GOLD if i < _level else UiArt.METAL_DARK)
	if active:
		UiArt.draw_bevel(self, rect.grow(-p), UiArt.GOLD, UiArt.GOLD)


func _draw_text(value: String, at: Vector2, color: Color) -> void:
	var font := UiArt.font(2)
	for offset: Vector2 in [Vector2(2, 0), Vector2(-2, 0), Vector2(0, 2), Vector2(0, -2), Vector2(2, 2)]:
		draw_string(font, at + offset, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font.fixed_size, UiArt.OUTLINE)
	draw_string(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font.fixed_size, color)
