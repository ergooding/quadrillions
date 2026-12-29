## PointerArrow — an arrow that hops above a button or a thing on the map, so that the player finds
## it. It lets clicks through.
class_name PointerArrow
extends Control

## How high it hops, in steps of hard pixels, and milliseconds for each step.
const HOPS: Array[float] = [0.0, 3.0, 6.0, 9.0, 6.0, 3.0]
const HOP_TIME: int = 90
const PIXEL: float = 3.0
## How wide each row of it is, from the top, in pixels.
const ROWS: Array[int] = [4, 4, 4, 4, 12, 10, 8, 6, 4, 2]
const HEIGHT: float = 30.0

var camera: Camera3D = null

var _button: Control = null
var _spot: Node3D = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# It has to be seen while time stands still.
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = UiArt.FILTER
	visible = false


## Point at a button, or at a building on the map, or at nothing if both are null.
func point_at(button: Control, spot: Node3D = null) -> void:
	_button = button
	_spot = spot
	visible = button != null or spot != null


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	var tip := Vector2.ZERO
	if is_instance_valid(_button):
		var rect := _button.get_global_rect()
		tip = Vector2(rect.get_center().x, rect.position.y)
		UiArt.draw_bevel(self, rect, UiArt.YELLOW, UiArt.YELLOW, 3.0)
	elif is_instance_valid(_spot) and camera != null and not camera.is_position_behind(_spot.global_position):
		tip = camera.unproject_position(_spot.global_position + Vector3.UP * 2.0)
		if tip.y > size.y - HUD.covered_bottom():
			return
	else:
		return
	var hop := HOPS[Time.get_ticks_msec() / HOP_TIME % HOPS.size()]
	var top := (tip - Vector2(0.0, HEIGHT + 4.0 + hop)).round()
	for is_edge: bool in [true, false]:
		for row: int in range(ROWS.size()):
			var width := ROWS[row] * PIXEL
			var bar := Rect2(top.x - width * 0.5, top.y + row * PIXEL, width, PIXEL)
			draw_rect(bar.grow(PIXEL) if is_edge else bar, UiArt.OUTLINE if is_edge else UiArt.YELLOW)
