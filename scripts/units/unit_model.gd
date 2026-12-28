## UnitModel — draws all units of one type that has a model. UnitManager owns one per type.
##
## The model holds a mesh for every pose, named after its motion and number: "walk_00",
## "work_00" and so on, and "idle". Each pose is one MultiMesh, and a unit is put into the one
## of the pose it is in, so that hundreds of them stay cheap.
class_name UnitModel
extends Node3D

## How far a unit gets with one round of walking, in world units. It must fit the model, or its
## feet slide: see gait in art/worker.py.
const STRIDE: float = 1.111
## Rounds of work per second.
const WORK_SPEED: float = 1.1
## Slower than this, in world units per second, it stands.
const STANDING_SPEED: float = 0.3

var _motions: Dictionary = {}   # name -> Array[MultiMesh], in order
var _counts: Dictionary = {}    # MultiMesh -> units in it


func _init(data: UnitData) -> void:
	name = "UnitModel_" + data.id
	var model := data.model.instantiate()
	var poses := model.get_children()
	poses.sort_custom(func(a: Node, b: Node) -> bool: return String(a.name) < String(b.name))
	for pose: Node in poses:
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = (pose as MeshInstance3D).mesh
		multimesh.instance_count = UnitManager.MAX_UNITS
		multimesh.visible_instance_count = 0
		var node := MultiMeshInstance3D.new()
		node.multimesh = multimesh
		node.material_override = BuildingLook.finished_material(data.color)
		add_child(node)
		var motion := String(pose.name).get_slice("_", 0)
		if not _motions.has(motion):
			_motions[motion] = []
		_motions[motion].append(multimesh)
	model.free()


## Start over with the units of this frame.
func begin() -> void:
	for motion: Array in _motions.values():
		for pose: MultiMesh in motion:
			_counts[pose] = 0


func draw(unit: PlayerUnit, delta: float) -> void:
	var moved := 0.0 if unit.drawn_at == Vector3.INF else unit.position.distance_to(unit.drawn_at)
	unit.drawn_at = unit.position
	unit.work_shown -= delta
	var pose: MultiMesh = null
	if moved > STANDING_SPEED * delta:
		unit.walked += moved
		pose = _pose("walk", unit.walked / STRIDE)
	elif unit.work_shown > 0.0:
		unit.walked += WORK_SPEED * delta
		pose = _pose("work", unit.walked)
	else:
		pose = _pose("idle", 0.0)
	# The front of a model is +Z.
	pose.set_instance_transform(_counts[pose], Transform3D(
		Basis.looking_at(-unit.mover.facing), Terrain.lift(unit.position)
	))
	_counts[pose] += 1


func finish() -> void:
	for pose: MultiMesh in _counts:
		pose.visible_instance_count = _counts[pose]


## rounds: how many times it went through the motion, of which only the fraction counts.
func _pose(motion: String, rounds: float) -> MultiMesh:
	var poses: Array = _motions[motion]
	return poses[int(fposmod(rounds, 1.0) * poses.size()) % poses.size()]
