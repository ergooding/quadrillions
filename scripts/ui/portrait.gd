## Portrait — a small green screen showing a slowly turning model of one building or unit type.
class_name Portrait
extends Control

const TURN_SPEED: float = 0.7

var _viewport: SubViewport = null
var _stage: ModelStage = null
var _shown: Resource = null
## Shows the model as the tube does, in a few shades of green.
var _picture: TextureRect = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = UiArt.FILTER

	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	_stage = ModelStage.new()
	_viewport.add_child(_stage)
	_picture = TextureRect.new()
	_picture.texture = _viewport.get_texture()
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_picture.visible = _shown != null
	var look := ShaderMaterial.new()
	look.shader = preload("res://scripts/ui/phosphor.gdshader")
	look.set_shader_parameter("dark", UiArt.SCREEN)
	look.set_shader_parameter("dim", UiArt.INK.darkened(0.55))
	look.set_shader_parameter("ink", UiArt.INK)
	look.set_shader_parameter("hot", UiArt.TEXT)
	_picture.material = look
	add_child(_picture)
	add_child(ScreenGlass.new())
	_fit()
	get_viewport().size_changed.connect(_fit)


## Draw as many pixels as it takes up in the window, so that it looks like the game behind it.
func _fit() -> void:
	var pixels := get_viewport().get_final_transform().get_scale().x
	_viewport.size = Vector2i(size * pixels)
	(_picture.material as ShaderMaterial).set_shader_parameter("dot_size", maxf(floorf(pixels), 1.0))


## Show a BuildingData, EnemyData or UnitData, or null for an empty screen.
func show_type(data: Resource) -> void:
	if data == _shown:
		return
	_shown = data
	_picture.visible = data != null
	_stage.show_type(data)
	_viewport.render_target_update_mode = (
		SubViewport.UPDATE_ALWAYS if data != null else SubViewport.UPDATE_DISABLED)


func _process(delta: float) -> void:
	if _shown != null:
		_stage.turn_by(TURN_SPEED * delta)


func _draw() -> void:
	UiArt.draw_screen(self, Rect2(Vector2.ZERO, size))
