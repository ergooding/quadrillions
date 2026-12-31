## RoundButton — a round button in a yellow ring, for what is hit in a hurry. Only the round part
## can be clicked. Its letter stands beside it, and its word on it, or on a plate below.
class_name RoundButton
extends ConsoleButton

const RING := Color(0.80, 0.62, 0.16)
const PLATE_HEIGHT: float = 15.0

var radius: float = 30.0


func _center() -> Vector2:
	return (size * 0.5).floor()


func _has_point(point: Vector2) -> bool:
	return point.distance_to(_center()) <= radius


func _draw() -> void:
	var down := is_down()
	var ring := UiArt.AMBER.lightened(0.3) if active or is_hovered() and not dimmed else RING
	var color := tone.darkened(0.4) if dimmed else tone
	UiArt.draw_round_key(self, _center(), radius, color, down, ring)
	var shift := Vector2(0.0, 1.0 if down else -1.0)
	var ink := UiArt.PRINT_DIM if dimmed else UiArt.PRINT
	if icon != null:
		var shown := UiArt.on_key(icon)
		draw_texture(
			shown, (_center() - shown.get_size() * 0.5).floor() + shift,
			Color(0.6, 0.6, 0.6) if dimmed else Color.WHITE)
		var letters := 1.25
		var width := UiArt.text_width(word, letters)
		var plate := Rect2(
			floorf(_center().x - width * 0.5) - 5.0, size.y - PLATE_HEIGHT, width + 10.0, PLATE_HEIGHT)
		UiArt.draw_round(self, plate, UiArt.OUTLINE, 2)
		UiArt.draw_text(self, word, plate.position + Vector2(5.0, 11.0), ink, letters)
	else:
		var letters := 2.0
		while letters > 1.0 and UiArt.text_width(word, letters) > radius * 2.0 - 14.0:
			letters -= 0.25
		UiArt.draw_text(self, word, (_center() + Vector2(
			-UiArt.text_width(word, letters) * 0.5, UiArt.cap_height(letters) * 0.5)).round() + shift,
			ink, letters)
	if hotkey != "":
		UiArt.draw_text(self, hotkey, Vector2(1.0, 15.0), ink)
