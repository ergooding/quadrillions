## Splats — what is left of natives that are too small to fall over: they burst, and leave a
## spot on the ground that dries up and fades. HordeManager owns it and tells it who burst.
## It is only a look.
##
## All spots are one MultiMesh that splat.gdshader draws by their age. So one costs a line
## here and nothing afterwards, and the oldest gives its place to the next.
class_name Splats
extends MultiMeshInstance3D

const MOST: int = 1500
## Seconds until a spot is gone.
const LIFE: float = 9.0
## How wide a spot is, compared to the height of whoever left it.
const WIDTH: float = 2.2

var _next: int = 0
var _clock: float = 0.0
var _material: ShaderMaterial = null


func _ready() -> void:
	name = "Splats"
	var square := PlaneMesh.new()
	square.size = Vector2(2.0, 2.0)
	_material = ShaderMaterial.new()
	_material.shader = preload("res://scripts/effects/splat.gdshader")
	Terrain.drape(_material)
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var side := float(BuildGrid.GRID_SIZE)
	custom_aabb = AABB(Vector3(0.0, -5.0, 0.0), Vector3(side, 40.0, side))
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = square
	multimesh.instance_count = MOST
	clear()


func _process(delta: float) -> void:
	_clock += delta
	_material.set_shader_parameter("now", _clock)


## One burst at a spot on flat ground. way is where it was hit towards, or nothing.
func add(at: Vector3, way: Vector3, height: float, color: Color) -> void:
	var reach := height * WIDTH * randf_range(0.8, 1.25)
	var ahead := way if way != Vector3.ZERO else Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	var side := ahead.cross(Vector3.UP)
	# Longer along the way of the shot, and further on.
	var length := 1.35 if way != Vector3.ZERO else 1.0
	multimesh.set_instance_transform(_next, Transform3D(
		Basis(side * reach, Vector3(_clock, LIFE * randf_range(0.7, 1.0), randf()), ahead * reach * length),
		at + way * reach * 0.4
	))
	multimesh.set_instance_color(_next, color)
	_next = (_next + 1) % MOST


func clear() -> void:
	for i: int in range(MOST):
		multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO))
