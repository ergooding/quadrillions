## HandbookLink — a name that opens its article in the Handbook when clicked. On a button, the
## rest of the button still works.
class_name HandbookLink
extends Label

var article: String = ""


static func create(title: String) -> HandbookLink:
	var result := HandbookLink.new()
	UiArt.style_label(result, HandbookWindow.LINK_COLOR)
	result.article = title
	result.text = title
	result.mouse_filter = Control.MOUSE_FILTER_PASS
	result.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	result.mouse_entered.connect(
		func() -> void: result.add_theme_color_override("font_color", UiArt.GOLD))
	result.mouse_exited.connect(
		func() -> void: result.add_theme_color_override("font_color", HandbookWindow.LINK_COLOR))
	return result


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if event.pressed:
			HandbookWindow.open(get_tree(), article)
