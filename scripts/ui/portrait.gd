## Portrait — a small screen showing a slowly turning model of one building or unit type.
class_name Portrait
extends Control

const TURN_SPEED: float = 0.7

var _viewport: SubViewport = null
var _stage: ModelStage = null
var _shown: Resource = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = UiArt.FILTER

	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	_stage = ModelStage.new()
	_viewport.add_child(_stage)
	_fit()
	get_viewport().size_changed.connect(_fit)


## Draw as many pixels as it takes up in the window, so that it looks like the game behind it.
func _fit() -> void:
	_viewport.size = Vector2i(size * get_viewport().get_final_transform().get_scale())


## Show a BuildingData, EnemyData or UnitData, or null for an empty screen.
func show_type(data: Resource) -> void:
	if data == _shown:
		return
	_shown = data
	queue_redraw()
	_stage.show_type(data)
	_viewport.render_target_update_mode = (
		SubViewport.UPDATE_ALWAYS if data != null else SubViewport.UPDATE_DISABLED)


func _process(delta: float) -> void:
	if _shown != null:
		_stage.turn_by(TURN_SPEED * delta)


func _draw() -> void:
	UiArt.draw_screen(self, Rect2(Vector2.ZERO, size))
	if _shown != null:
		draw_texture_rect(_viewport.get_texture(), Rect2(Vector2.ZERO, size), false)
