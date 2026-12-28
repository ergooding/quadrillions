## Scaffold — the frame around a building that is being put up or upgraded: four hydraulic
## posts, and a ring that climbs them as the building grows. While somebody works on it, a
## welding head runs around the ring and throws sparks. BuildingLook makes and moves it.
class_name Scaffold
extends Node3D

const POST_COLOR := Color(0.13, 0.14, 0.165)
const ROD_COLOR := Color(0.78, 0.8, 0.84)
const RING_COLOR := Color(0.62, 0.36, 0.06)
const SPARK_COLOR := Color(1.0, 0.72, 0.3)

const POST_WIDTH: float = 0.09
const RING_WIDTH: float = 0.05
## How fast the welding head goes around, in world units per second.
const HEAD_SPEED: float = 2.6
const FOLD_TIME: float = 0.45

static var _materials: Dictionary = {}
static var _box: BoxMesh = null
static var _spark_mesh: BoxMesh = null

## True while somebody works on the building.
var is_working: bool = false

var _size := Vector2.ONE
var _top: float = 1.0
var _rods: Array[MeshInstance3D] = []
var _ring: Node3D = null
var _head: MeshInstance3D = null
var _sparks: CPUParticles3D = null
var _way: float = 0.0


func _init(footprint: Vector2, top: float) -> void:
	_size = footprint - Vector2.ONE * 0.1
	_top = top
	_way = randf() * 10.0
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.5, 0.5]:
			var corner := Vector3(x * _size.x, 0.0, z * _size.y)
			var post := _add_box(self, Vector3(POST_WIDTH, top * 0.45, POST_WIDTH), POST_COLOR)
			post.position = corner + Vector3(0.0, top * 0.225, 0.0)
			var rod := _add_box(self, Vector3(POST_WIDTH * 0.55, 1.0, POST_WIDTH * 0.55), ROD_COLOR)
			rod.position = corner
			_rods.append(rod)
	_ring = Node3D.new()
	add_child(_ring)
	for side: float in [-0.5, 0.5]:
		_add_box(_ring, Vector3(_size.x, RING_WIDTH, RING_WIDTH), RING_COLOR).position.z = side * _size.y
		_add_box(_ring, Vector3(RING_WIDTH, RING_WIDTH, _size.y), RING_COLOR).position.x = side * _size.x
	_head = _add_box(_ring, Vector3.ONE * 0.17, POST_COLOR)


## Made when the work starts, because most sites wait for their turn.
func _add_sparks() -> void:
	_sparks = CPUParticles3D.new()
	if _spark_mesh == null:
		_spark_mesh = BoxMesh.new()
		_spark_mesh.size = Vector3.ONE * 0.035
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = SPARK_COLOR
		_spark_mesh.material = material
	_sparks.mesh = _spark_mesh
	_sparks.amount = 14
	_sparks.lifetime = 0.45
	_sparks.local_coords = false
	_sparks.direction = Vector3.UP
	_sparks.spread = 70.0
	_sparks.initial_velocity_min = 0.8
	_sparks.initial_velocity_max = 2.4
	_sparks.gravity = Vector3(0.0, -7.0, 0.0)
	_sparks.emitting = false
	_sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.add_child(_sparks)


## Bring the ring to a height above the ground.
func show_at(height: float) -> void:
	_ring.position.y = height
	for rod: MeshInstance3D in _rods:
		rod.scale.y = height + 0.12
		rod.position.y = rod.scale.y * 0.5


## Sink into the ground and disappear.
func fold_up() -> void:
	is_working = false
	var tween := create_tween().set_parallel().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(self, "position:y", -_top - 0.4, FOLD_TIME)
	tween.chain().tween_callback(queue_free)


func _process(delta: float) -> void:
	var works := is_working and not get_tree().paused
	if works and _sparks == null:
		_add_sparks()
	if _sparks != null:
		_sparks.emitting = works
	if not works:
		return
	_way = fposmod(_way + HEAD_SPEED * delta, 2.0 * (_size.x + _size.y))
	var at := _way
	var half := _size * 0.5
	var spot := Vector3.ZERO
	if at < _size.x:
		spot = Vector3(at - half.x, 0.0, half.y)
	elif at < _size.x + _size.y:
		spot = Vector3(half.x, 0.0, half.y - (at - _size.x))
	elif at < 2.0 * _size.x + _size.y:
		spot = Vector3(half.x - (at - _size.x - _size.y), 0.0, -half.y)
	else:
		spot = Vector3(-half.x, 0.0, at - 2.0 * _size.x - _size.y - half.y)
	_head.position = spot
	_sparks.position = spot * 0.8


func _add_box(parent: Node3D, size: Vector3, color: Color) -> MeshInstance3D:
	if _box == null:
		_box = BoxMesh.new()
	if not _materials.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		_materials[color] = material
	var result := MeshInstance3D.new()
	result.mesh = _box
	result.scale = size
	result.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	result.material_override = _materials[color]
	parent.add_child(result)
	return result
