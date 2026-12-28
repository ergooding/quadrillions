## IconStudio — takes a picture of the model of each building and unit, and uses it as the icon.
## Types without a model keep the one that UiArt paints. Created by the HUD, which says which
## types to take. The pictures are kept for later runs.
class_name IconStudio
extends Node

static var _taken: Dictionary = {}   # id -> true

var _waiting: Array[EntityData] = []
var _viewport: SubViewport = null
var _stage: ModelStage = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.size = UiArt.ICON_SHOWN
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	_stage = ModelStage.new()
	_viewport.add_child(_stage)


## Take a picture of a type soon, if it has a model and there is none yet.
func add(data: EntityData) -> void:
	if data.model != null and data.icon == "" and not _taken.has(data.id):
		_taken[data.id] = true
		_waiting.append(data)
		if _waiting.size() == 1:
			_work()


func _exit_tree() -> void:
	for data: EntityData in _waiting:
		_taken.erase(data.id)


## One picture after another, so that the game doesn't stutter.
func _work() -> void:
	if DisplayServer.get_name() == "headless":
		return   # nothing is drawn there
	while not _waiting.is_empty():
		var data := _waiting[0]
		_stage.show_type(data)
		_stage.turn_to(ModelStage.ICON_ANGLE)
		_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		if not is_inside_tree():
			return
		var picture := _viewport.get_texture().get_image()
		picture.convert(Image.FORMAT_RGBA8)
		var icon := UiArt.scenery()
		icon.blend_rect(picture, Rect2i(Vector2i.ZERO, picture.get_size()), Vector2i.ZERO)
		UiArt.set_icon(data.id, icon)
		_waiting.pop_front()
