## TaskOverlay — a PlayerTask in a few large words at the top of the map. They let clicks through.
class_name TaskOverlay
extends Control

const LETTERS: float = 3.0
const FADE_TIME: float = 0.4

var _title: Label = null
var _hint: Label = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_TOP_WIDE)
	_title = _add_label(UiArt.GOLD, LETTERS, 0.0)
	_hint = _add_label(UiArt.TEXT, 2.0, 34.0)


func show_task(task: PlayerTask, hint: String) -> void:
	visible = task != null
	if task == null:
		return
	var text := task.title_with_progress() if not task.is_done else "Done: " + task.title
	if _title.text != text:
		_title.text = text
		_title.add_theme_color_override("font_color", UiArt.GREEN if task.is_done else UiArt.GOLD)
		_title.modulate.a = 0.0
		var fade := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		fade.tween_property(_title, "modulate:a", 1.0, FADE_TIME)
	_hint.text = "" if task.is_done else hint


func _add_label(color: Color, letters: float, y: float) -> Label:
	var label := UiArt.label("", color, letters)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	label.offset_top = y
	add_child(label)
	return label
