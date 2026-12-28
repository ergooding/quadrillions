## PoseModel — draws all units or enemies of one type. UnitManager and HordeManager own one per
## type.
##
## The model holds a mesh for every pose, named after its motion and number: "walk_00",
## "attack_00", "work_00" and so on, and "idle". Each pose is one MultiMesh, and everybody is
## put into the one of the pose they are in, so that thousands stay cheap. A type without a
## model is a capsule in its color.
##
## Every frame: begin, pose_of for everybody and count it, make_room, put everybody, finish.
class_name PoseModel
extends Node3D

## Numbers that the graphics card gets for each of them: a transform.
const NUMBERS: int = 12

## How many are in each pose. Whoever picks a pose adds to it.
var counts: PackedInt32Array = PackedInt32Array()

var _meshes: Array[MultiMesh] = []
var _numbers: Array[PackedFloat32Array] = []
## Motion -> the number of its first pose, and how many it has.
var _motions: Dictionary = {}   # String -> Vector2i
## How high above the ground the middle of the mesh is.
var _middle: float = 0.0


func _init(data: EntityData) -> void:
	name = "PoseModel_" + data.id
	if data.model == null:
		var capsule := CapsuleMesh.new()
		capsule.radius = data.get("radius")
		capsule.height = data.height
		_middle = data.height * 0.5
		var plain := StandardMaterial3D.new()
		plain.albedo_color = data.color
		_add_pose("idle", capsule, plain)
	else:
		var model := data.model.instantiate()
		var poses := model.get_children()
		poses.sort_custom(func(a: Node, b: Node) -> bool: return String(a.name) < String(b.name))
		for pose: Node in poses:
			_add_pose(
				String(pose.name).get_slice("_", 0), (pose as MeshInstance3D).mesh,
				BuildingLook.finished_material(data.color)
			)
		model.free()
	counts.resize(_meshes.size())


## The mesh of something that stands still, for pictures of it.
static func idle_mesh(data: EntityData) -> Mesh:
	var model := data.model.instantiate()
	var mesh := (model.get_node("idle") as MeshInstance3D).mesh
	model.free()
	return mesh


func _add_pose(motion: String, mesh: Mesh, material: Material) -> void:
	var first: Vector2i = _motions.get(motion, Vector2i(_meshes.size(), 0))
	_motions[motion] = first + Vector2i(0, 1)
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	var node := MultiMeshInstance3D.new()
	node.multimesh = multimesh
	node.material_override = material
	# They can be anywhere on the map.
	var side := float(BuildGrid.GRID_SIZE)
	node.custom_aabb = AABB(Vector3(0.0, -5.0, 0.0), Vector3(side, 40.0, side))
	add_child(node)
	_meshes.append(multimesh)
	_numbers.append(PackedFloat32Array())


func begin() -> void:
	counts.fill(0)


## The number of a pose. rounds is how many times it went through the motion, of which only the
## fraction counts. A model that lacks the motion stands still.
func pose_of(motion: String, rounds: float) -> int:
	var poses: Vector2i = _motions.get(motion, _motions["idle"])
	return poses.x + int(fposmod(rounds, 1.0) * poses.y) % poses.y


## The motion that a pose belongs to.
func motion_of(pose: int) -> String:
	for motion: String in _motions:
		if pose >= _motions[motion].x and pose < _motions[motion].x + _motions[motion].y:
			return motion
	return ""


## Once everybody is counted.
func make_room() -> void:
	for pose: int in range(counts.size()):
		var multimesh := _meshes[pose]
		if counts[pose] > multimesh.instance_count:
			# Some extra, because changing the size takes longer.
			multimesh.instance_count = counts[pose] * 2 + 16
		multimesh.visible_instance_count = counts[pose]
		if counts[pose] > 0:
			var numbers := PackedFloat32Array()
			numbers.resize(multimesh.instance_count * NUMBERS)
			_numbers[pose] = numbers
	counts.fill(0)


## Upright, with +Z, the front of a model, in the direction it faces.
func put(pose: int, x: float, y: float, z: float, facing: Vector3) -> void:
	var i := counts[pose] * NUMBERS
	counts[pose] += 1
	var out := _numbers[pose]
	out[i] = facing.z
	out[i + 2] = facing.x
	out[i + 3] = x
	out[i + 5] = 1.0
	out[i + 7] = y + _middle
	out[i + 8] = -facing.x
	out[i + 10] = facing.z
	out[i + 11] = z


## Hand it all to the graphics card in one go, which is much faster than one by one.
func finish() -> void:
	for pose: int in range(counts.size()):
		if counts[pose] > 0:
			_meshes[pose].buffer = _numbers[pose]
