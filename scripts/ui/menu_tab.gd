## MenuTab — a flip switch above the build menu with a name beside it, in which the letter that
## opens it is lit.
class_name MenuTab
extends ConsoleButton

const LETTERS: float = 1.5
const GAP: float = 5.0
const SWITCH := Vector2(15.0, 22.0)

var title: String = ""


## How much room a name takes with its switch.
static func width_of(name_: String) -> float:
	return SWITCH.x + GAP + UiArt.text_width(name_, LETTERS)


func _draw() -> void:
	var x := floorf((size.x - width_of(title)) * 0.5)
	UiArt.draw_switch(self, Rect2(Vector2(x, floorf((size.y - SWITCH.y) * 0.5)), SWITCH), active)
	x += SWITCH.x + GAP
	var baseline := roundf((size.y + UiArt.cap_height(LETTERS)) * 0.5)
	var key_at := title.to_upper().find(hotkey)
	var words := UiArt.PRINT if active or is_hovered() else UiArt.PRINT_DIM
	for part: Array in [
		[title.left(key_at), words], [title.substr(key_at, 1), UiArt.AMBER],
		[title.substr(key_at + 1), words]]:
		if part[0] != "":
			x += UiArt.draw_text(self, part[0], Vector2(x, baseline), part[1], LETTERS)
