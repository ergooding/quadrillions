## FramedPanel — a metal plate, optionally with dark screens sunk into it.
## Blocks the mouse, so clicks on the interface never reach the map behind it.
class_name FramedPanel
extends Control

## Screens to cut into the plate, in local coordinates. Right and bottom edges
## given as zero or less are measured from the plate's own right and bottom.
var screens: Array[Rect2] = []
var rivets: bool = true


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	resized.connect(queue_redraw)


func _draw() -> void:
	UiArt.draw_plate(self, Rect2(Vector2.ZERO, size), rivets)
	for screen: Rect2 in screens:
		var rect := screen
		if rect.size.x <= 0.0:
			rect.size.x += size.x - rect.position.x
		if rect.size.y <= 0.0:
			rect.size.y += size.y - rect.position.y
		UiArt.draw_screen(self, rect)
