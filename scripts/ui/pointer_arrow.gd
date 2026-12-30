## PointerArrow — an arrow that hops above a button or a building on the map, so that the player
## finds it. A building also gets a frame with its name, because the way of the enemies is drawn in
## arrows too. If it is out of view, the arrow is at the edge and shows where to go. It lets clicks
## through.
class_name PointerArrow
extends Control

## How far it hops, in steps of hard pixels, and milliseconds for each step.
const HOPS: Array[float] = [0.0, 3.0, 6.0, 9.0, 6.0, 3.0]
const HOP_TIME: int = 90
const PIXEL: float = 3.0
## How wide each row of it is, from the end to the tip, in pixels.
const ROWS: Array[int] = [4, 4, 4, 4, 12, 10, 8, 6, 4, 2]
## Between the tip and what it points at.
const GAP: float = 4.0
## The frame around a building: how long its corners are, and how far it keeps away.
const CORNER: float = 15.0
const FRAME_GAP: float = 6.0
## How far from the edge of the view the arrow stays for what is out of it.
const EDGE: float = 14.0
## The same from the top, below the words of the task.
const TOP_EDGE: float = 118.0

# Set by the HUD.
var camera: Camera3D = null
var placer: BuildingPlacer = null

var _button: Control = null
var _building: Node3D = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# It has to be seen while time stands still.
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = UiArt.FILTER
	visible = false


## Point at a button, or at a building on the map, or at nothing if both are null.
func point_at(button: Control, building: Node3D = null) -> void:
	_button = button
	_building = building
	visible = button != null or building != null


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	if is_instance_valid(_button):
		var rect := _button.get_global_rect()
		UiArt.draw_bevel(self, rect, UiArt.YELLOW, UiArt.YELLOW, 3.0)
		_draw_arrow(Vector2(rect.get_center().x, rect.position.y), Vector2.DOWN)
	elif is_instance_valid(_building) and camera != null and placer != null:
		_point_at_building()


func _point_at_building() -> void:
	var view := Rect2(0.0, HUD.covered_top(), size.x, size.y - HUD.covered_top() - HUD.covered_bottom())
	# Where it is drawn, on ground of any height.
	var box := placer.building_box(_building)
	var center := box.get_center()
	if camera.is_position_behind(center):
		_draw_arrow(Vector2(view.get_center().x, view.end.y - EDGE), Vector2.DOWN)
		return
	var middle := TubeGlass.to_screen(camera.unproject_position(center))
	if not view.has_point(middle):
		var at := middle.clamp(view.position + Vector2(EDGE, TOP_EDGE), view.end - Vector2.ONE * EDGE)
		var way := middle - at
		_draw_arrow(
			at, Vector2(signf(way.x), 0.0) if absf(way.x) > absf(way.y) else Vector2(0.0, signf(way.y)))
		return
	var frame := Rect2(middle, Vector2.ZERO)
	for i: int in range(8):
		frame = frame.expand(TubeGlass.to_screen(camera.unproject_position(box.get_endpoint(i))))
	frame = Rect2(frame.position.round(), frame.size.round()).grow(FRAME_GAP)
	_draw_corners(frame)
	var title: String = (_building.get_meta("building_data") as BuildingData).display_name
	UiArt.draw_text(
		self, title,
		Vector2(roundf(frame.get_center().x - UiArt.text_width(title) * 0.5), frame.end.y + 20.0),
		UiArt.YELLOW)
	_draw_arrow(Vector2(frame.get_center().x, frame.position.y), Vector2.DOWN)


## The four corners of a frame, with a dark edge.
func _draw_corners(frame: Rect2) -> void:
	for is_edge: bool in [true, false]:
		for right: float in [0.0, 1.0]:
			for down: float in [0.0, 1.0]:
				var corner := frame.position + frame.size * Vector2(right, down)
				for bar: Vector2 in [Vector2(CORNER, PIXEL), Vector2(PIXEL, CORNER)]:
					var rect := Rect2(corner - bar * Vector2(right, down), bar)
					draw_rect(rect.grow(2.0) if is_edge else rect, UiArt.OUTLINE if is_edge else UiArt.YELLOW)


## An arrow up to a spot, in one of the four directions.
func _draw_arrow(to: Vector2, way: Vector2) -> void:
	var hop := HOPS[Time.get_ticks_msec() / HOP_TIME % HOPS.size()]
	var tip := (to - way * (GAP + hop)).round()
	for is_edge: bool in [true, false]:
		for row: int in range(ROWS.size()):
			var half := ROWS[row] * PIXEL * 0.5
			var from := tip - way * (ROWS.size() - row) * PIXEL - way.orthogonal() * half
			var bar := Rect2(from, Vector2.ZERO).expand(from + way * PIXEL + way.orthogonal() * half * 2.0)
			draw_rect(bar.grow(PIXEL) if is_edge else bar, UiArt.OUTLINE if is_edge else UiArt.YELLOW)
