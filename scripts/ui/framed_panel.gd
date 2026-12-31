## FramedPanel — a case of cast metal, optionally with picture tubes sunk into it.
## As a slip it is only a dark sheet with a thin edge, for what lies on the map.
## Blocks the mouse, so clicks on the interface never reach the map behind it.
class_name FramedPanel
extends Control

## Screens to cut into the plate, in local coordinates. Right and bottom edges
## given as zero or less are measured from the plate's own right and bottom.
var screens: Array[Rect2] = []
## Small screws in the corners.
var rivets: bool = true
## Without metal and frame, and a little transparent.
var is_slip: bool = false

var _glass: ScreenGlass = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = UiArt.FILTER
	resized.connect(queue_redraw)
	# An internal child at the back of the list stays over all that is added later.
	_glass = ScreenGlass.new()
	add_child(_glass, false, Node.INTERNAL_MODE_BACK)


func _draw() -> void:
	var panes: Array[Rect2] = []
	if is_slip:
		UiArt.draw_slip(self, Rect2(Vector2.ZERO, size))
	else:
		UiArt.draw_plate(self, Rect2(Vector2.ZERO, size), rivets)
		for screen: Rect2 in screens:
			var rect := screen
			if rect.size.x <= 0.0:
				rect.size.x += size.x - rect.position.x
			if rect.size.y <= 0.0:
				rect.size.y += size.y - rect.position.y
			UiArt.draw_screen(self, rect)
			panes.append(rect)
	_glass.visible = not panes.is_empty()
	_glass.panes = panes
	_glass.queue_redraw()
