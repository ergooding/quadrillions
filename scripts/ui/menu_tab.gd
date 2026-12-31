## MenuTab — a tab above the build menu: a picture and a name, in which the letter that opens it
## is gold.
class_name MenuTab
extends ConsoleButton

const LETTERS: float = 1.5
const GAP: float = 4.0

var title: String = ""


## How much room a name takes with its picture.
static func width_of(name_: String) -> float:
	return UiArt.ICON_SIZE.x + GAP + UiArt.text_width(name_, LETTERS)


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, UiArt.OUTLINE)
	UiArt.draw_stone(self, rect.grow(-1.0))
	if active:
		draw_rect(rect.grow(-1.0), Color(1.0, 0.82, 0.30, 0.16))
		UiArt.draw_bevel(self, rect.grow(-1.0), UiArt.METAL_LIGHT, UiArt.METAL_LIGHT)
		draw_rect(Rect2(1.0, 1.0, size.x - 2.0, 2.0), UiArt.GOLD)
	else:
		draw_rect(rect.grow(-1.0), Color(0.0, 0.0, 0.0, 0.15 if is_hovered() else 0.45))
		UiArt.draw_bevel(self, rect.grow(-1.0), UiArt.METAL, UiArt.METAL_DARK)
	var shown := Vector2(UiArt.ICON_SIZE)
	var x := floorf((size.x - width_of(title)) * 0.5)
	draw_texture_rect(icon, Rect2(Vector2(x, floorf((size.y - shown.y) * 0.5)), shown), false,
		Color.WHITE if active or is_hovered() else Color(0.7, 0.7, 0.7))
	x += shown.x + GAP
	var baseline := roundf((size.y + UiArt.cap_height(LETTERS)) * 0.5)
	var key_at := title.to_upper().find(hotkey)
	var words := UiArt.TEXT if active or is_hovered() else UiArt.TEXT_DIM
	for part: Array in [
		[title.left(key_at), words], [title.substr(key_at, 1), UiArt.GOLD],
		[title.substr(key_at + 1), words]]:
		if part[0] != "":
			x += UiArt.draw_text(self, part[0], Vector2(x, baseline), part[1], LETTERS)
