## TaskList — a PlayerTask in the box of the mission: what was done before with a tick, the task
## itself, and how to do it.
class_name TaskList
extends Control

const BOX: float = 14.0
const TEXT_X: float = BOX + 8.0

var _shown: String = ""
var _next_y: float = 0.0
## Top of every box -> whether it is ticked.
var _boxes: Dictionary = {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = UiArt.FILTER


## Show a task, or nothing for null. Its height is then size.y.
func show_task(task: PlayerTask) -> void:
	var now := "" if task == null else "|".join([
		task.place, "|".join(task.done_before), task.title_with_progress(), task.detail, task.is_done])
	if now == _shown:
		return
	_shown = now
	_next_y = 0.0
	_boxes.clear()
	for child: Node in get_children():
		child.queue_free()
	if task != null:
		if task.place != "":
			_add(task.place, UiArt.TEXT_DIM, 0.0)
		for title: String in task.done_before:
			_add_box(true)
			_add(title, UiArt.GREEN, TEXT_X)
		_add_box(task.is_done)
		_add(task.title_with_progress(), UiArt.GREEN if task.is_done else UiArt.GOLD, TEXT_X)
		if not task.is_done and task.detail != "":
			_add(task.detail, UiArt.TEXT, TEXT_X)
		_next_y += 6.0
	size.y = _next_y
	queue_redraw()


func _add_box(is_ticked: bool) -> void:
	_boxes[_next_y - 1.0] = is_ticked


func _add(text: String, color: Color, x: float) -> void:
	var label := UiArt.label(text, color, 1.5)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.position = Vector2(x, _next_y)
	label.size.x = size.x - x
	add_child(label)
	_next_y += label.get_minimum_size().y + 3.0


func _draw() -> void:
	for y: float in _boxes:
		var box := Rect2(0.0, y, BOX, BOX)
		draw_rect(box, UiArt.OUTLINE)
		UiArt.draw_bevel(self, box, UiArt.METAL_DARK, UiArt.METAL_LIGHT, 1.0)
		if _boxes[y]:
			for i: int in range(5):
				var down := i if i < 2 else 3 - i
				draw_rect(Rect2(box.position + Vector2(2.0 + i * 2.0, 5.0 + down * 2.0), Vector2(2.0, 4.0)), UiArt.GREEN)
