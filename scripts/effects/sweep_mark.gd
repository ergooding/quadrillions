## SweepMark — the ground that a sweep is going to hit. An arc fills up from whoever swings
## while they wind up, and flares when the blow lands. Looks only.
class_name SweepMark
extends Node3D

const COLOR := Color(1.0, 0.55, 0.20)
const FLARE_TIME: float = 0.22
## Edges of the arc are cut into pieces this long, in radians and world units, so that it lies
## on uneven ground.
const TURN_STEP: float = 0.12
const RING_STEP: float = 0.4

var _time: float = 0.0
var _wind_up: float = 0.0
var _filling: MeshInstance3D = null
var _material: ShaderMaterial = null


static func show_on(parent: Node3D, at: Vector3, way: Vector3, attack: AttackAbility) -> void:
	var mark := SweepMark.new()
	mark._wind_up = attack.wind_up
	mark.position = Vector3(at.x, Selection.MARKER_HEIGHT, at.z)
	mark.rotation.y = atan2(way.x, way.z)
	mark.process_mode = Node.PROCESS_MODE_PAUSABLE
	mark._build(attack.reach, deg_to_rad(attack.arc))
	parent.add_child(mark)


func _build(reach: float, arc: float) -> void:
	_add(_fan(reach - 0.12, reach, arc), Color(COLOR, 0.9))
	_filling = _add(_fan(0.0, reach, arc), Color(COLOR, 0.4))
	_material = _filling.material_override
	_filling.scale = Vector3(0.01, 1.0, 0.01)


func _process(delta: float) -> void:
	_time += delta
	if _time < _wind_up:
		var part := _time / _wind_up
		_filling.scale = Vector3(part, 1.0, part)
		return
	_filling.scale = Vector3.ONE
	var left := 1.0 - (_time - _wind_up) / FLARE_TIME
	if left <= 0.0:
		queue_free()
		return
	_material.set_shader_parameter("color", Color(COLOR.lightened(0.5), 0.8 * left))


func _add(mesh: Mesh, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = Terrain.marker_material(color)
	node.extra_cull_margin = 20.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


## A piece of a ring that looks along z.
static func _fan(inner: float, outer: float, arc: float) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var turns := maxi(ceili(arc / TURN_STEP), 1)
	var rings := maxi(ceili((outer - inner) / RING_STEP), 1)
	for i: int in range(turns):
		var a := Vector3.BACK.rotated(Vector3.UP, arc * (float(i) / turns - 0.5))
		var b := Vector3.BACK.rotated(Vector3.UP, arc * (float(i + 1) / turns - 0.5))
		for j: int in range(rings):
			var near := lerpf(inner, outer, float(j) / rings)
			var far := lerpf(inner, outer, float(j + 1) / rings)
			vertices.append_array([a * near, b * far, a * far, a * near, b * near, b * far])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return result
