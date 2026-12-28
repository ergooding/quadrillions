## ConsoleSlider — a slot with a knob that is dragged from the lowest to the highest value, and
## the value as a percentage. The mouse wheel moves it a step.
class_name ConsoleSlider
extends Control

signal moved(value: float)

const STEP: float = 0.05
const KNOB: float = 12.0
const NUMBER_WIDTH: float = 58.0

var lowest: float = 0.0
var highest: float = 1.0
var value: float = 0.0:
	set(next):
		value = next
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = UiArt.FILTER


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT != 0:
			_move_to(event.position.x)
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				_move_to(event.position.x)
			MOUSE_BUTTON_WHEEL_UP:
				_set_to(value + STEP)
			MOUSE_BUTTON_WHEEL_DOWN:
				_set_to(value - STEP)
	accept_event()


func _move_to(x: float) -> void:
	_set_to(lerpf(lowest, highest, clampf((x - KNOB * 0.5) / (_slot_width() - KNOB), 0.0, 1.0)))


func _set_to(next: float) -> void:
	next = clampf(snappedf(next, STEP), lowest, highest)
	if not is_equal_approx(next, value):
		value = next
		moved.emit(value)


func _slot_width() -> float:
	return size.x - NUMBER_WIDTH


func _draw() -> void:
	var share := inverse_lerp(lowest, highest, value)
	var slot := Rect2(0.0, floorf(size.y * 0.5) - 4.0, _slot_width(), 8.0)
	draw_rect(slot, UiArt.OUTLINE)
	draw_rect(Rect2(slot.position + Vector2.ONE, Vector2((slot.size.x - 2.0) * share, 6.0)),
		UiArt.GOLD.darkened(0.45))
	UiArt.draw_bevel(self, slot, UiArt.METAL_DARK, UiArt.METAL_LIGHT)
	var knob := Rect2(roundf((_slot_width() - KNOB) * share), 3.0, KNOB, size.y - 6.0)
	draw_rect(knob, UiArt.OUTLINE)
	UiArt.draw_stone(self, knob.grow(-1.0))
	UiArt.draw_bevel(self, knob.grow(-1.0), UiArt.METAL_LIGHT, UiArt.METAL_DARK)
	var text := "%d%%" % roundi(value * 100.0)
	UiArt.draw_text(self, text, Vector2(size.x - UiArt.text_width(text), floorf(size.y * 0.5) + 7.0), UiArt.TEXT)
