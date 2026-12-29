## ConsoleCheck — a box to tick, with a text beside it that can be clicked too. Ask is_ticked.
class_name ConsoleCheck
extends BaseButton

const BOX: float = 24.0

var text: String = ""
var is_ticked: bool = false:
	set(value):
		is_ticked = value
		queue_redraw()


func _init() -> void:
	# See ConsoleButton.
	focus_mode = Control.FOCUS_NONE
	texture_filter = UiArt.FILTER
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	pressed.connect(func() -> void: is_ticked = not is_ticked)


func _draw() -> void:
	var box := Rect2(0.0, floorf((size.y - BOX) * 0.5), BOX, BOX)
	draw_rect(box, UiArt.OUTLINE)
	draw_rect(box.grow(-1.0), UiArt.SCREEN)
	UiArt.draw_bevel(self, box.grow(-1.0), UiArt.METAL_DARK, UiArt.METAL_LIGHT, 2.0)
	if is_ticked:
		# A tick in hard pixels, down to the right and then up.
		for i: int in range(7):
			var down := i if i < 3 else 4 - i
			draw_rect(Rect2(
				box.position + Vector2(5.0 + i * 2.0, 11.0 + down * 2.0), Vector2(2.0, 5.0)), UiArt.GOLD)
	UiArt.draw_text(
		self, text, Vector2(BOX + 12.0, floorf(size.y * 0.5) + 7.0),
		UiArt.GOLD if is_hovered() else UiArt.TEXT)
