## ScreenGlass — the glass of a picture tube, over what the tube shows: fine dark lines and a faint
## reflection. A FramedPanel has one over its screens. Add it last to anything else with a screen.
class_name ScreenGlass
extends Control

## A dark line for every so many interface units.
const LINE_STEP: float = 3.0
const LINE_SHADE := Color(0.0, 0.0, 0.0, 0.20)
const SHINE := Color(1.0, 1.0, 1.0, 0.028)

## The parts of it that are glass. Without any it is all of it.
var panes: Array[Rect2] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)


func _ready() -> void:
	# The lines are as thick as whole pixels of the window, so that all are the same.
	get_viewport().size_changed.connect(queue_redraw)


func _draw() -> void:
	for pane: Rect2 in ([Rect2(Vector2.ZERO, size)] if panes.is_empty() else panes):
		_draw_pane(pane)


func _draw_pane(pane: Rect2) -> void:
	var pixels := get_viewport().get_final_transform().get_scale().x
	var step := maxf(roundf(LINE_STEP * pixels), 2.0) / pixels
	var thick := maxf(floorf(pixels), 1.0) / pixels
	var y := pane.position.y + step
	while y < pane.end.y - 1.0:
		draw_rect(Rect2(pane.position.x, y, pane.size.x, thick), LINE_SHADE)
		y += step
	var low := pane.position.y + pane.size.y * 0.55
	draw_colored_polygon(PackedVector2Array([
		pane.position + Vector2(6.0, 2.0), pane.position + Vector2(pane.size.x * 0.30, 2.0),
		Vector2(pane.position.x + pane.size.x * 0.16, low), Vector2(pane.position.x + 2.0, low),
		pane.position + Vector2(2.0, 6.0),
	]), SHINE)
