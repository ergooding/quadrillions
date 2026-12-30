## PoseModel — draws all units or enemies of one type. UnitManager and HordeManager own one per
## type.
##
## The model holds a mesh for every pose, named after its motion and number: "walk_00",
## "attack_00", "work_00" and so on, and "idle", "idle_01" and so on. Each pose is one MultiMesh, and everybody is
## put into the one of the pose they are in, so that thousands stay cheap. A type without a
## model is a capsule in its color.
##
## What an upgrade adds to a unit is in meshes of its own, one per pose: "graft1_walk_00" for the
## first step of its path. They show from show_grafts on.
##
## Every frame: begin, pose_of for everybody and count it, make_room, put everybody, finish.
class_name PoseModel
extends Node3D

## Numbers that the graphics card gets for each of them: a transform, how hurt it is, the
## pattern of its wounds and whether it is a native. The last three are for building.gdshader.
const NUMBERS: int = 16
const GRAFT: String = "graft"
## The same for the spot below each of them.
const SPOT_NUMBERS: int = 8
## Seconds that a blow takes to come back and to swing, for something as tall as a person.
const BACK_TIME: float = 0.16
const SWING_TIME: float = 0.28
## But no more than this share of the time between two blows.
const LONGEST_SWING: float = 0.6
## How far through the attack poses the limb is back at rest.
const AT_REST: float = 0.35
## Seconds for one round of idling.
const IDLE_TIME: float = 4.5
const PIXELS_PER_CELL: float = float(CrowdShade.PIXELS) / BuildGrid.GRID_SIZE

## How many are in each pose. Whoever picks a pose adds to it.
var counts: PackedInt32Array = PackedInt32Array()

var _meshes: Array[MultiMesh] = []
## The name and the plain mesh of every pose, in the same order, and the grafts by name.
var _pose_names: PackedStringArray = PackedStringArray()
var _plain: Array[Mesh] = []
var _grafts: Dictionary = {}
var _numbers: Array[PackedFloat32Array] = []
## Motion -> the number of its first pose, and how many it has.
var _motions: Dictionary = {}   # String -> Vector2i
## How high above the ground the middle of the mesh is.
var _middle: float = 0.0
var _size: float = 1.0
## How tall and how thick they are.
var _height: float = 1.0
var _radius: float = 0.0
var _native: float = 0.0
## Big ones strike slower.
var _slowness: float = 1.0
## True if its attack poses fill all of the time between two blows, so that it can use what it
## struck and wind up for the next one. Models that idle in several poses are made this way.
var _fills_the_wait: bool = false
## Seconds that passed in the game, and when it looked last.
var _clock: float = 0.0
var _looked_at: float = 0.0
## The spots below them, if there is a CrowdShade, and half of the width of one in its pixels.
var _spots: MultiMesh = null
var _spot_numbers: PackedFloat32Array = PackedFloat32Array()
var _spot_size: float = 0.0
var _spot_count: int = 0


func _init(data: EntityData, shade: CrowdShade = null) -> void:
	name = "PoseModel_" + data.id
	if data.model == null:
		var capsule := CapsuleMesh.new()
		capsule.radius = data.get("radius")
		capsule.height = data.height
		_middle = data.height * 0.5
		var plain := StandardMaterial3D.new()
		plain.albedo_color = data.color
		_add_pose("idle", capsule, plain)
	_height = data.height
	_native = 1.0 if data is EnemyData else 0.0
	_radius = data.get("radius")
	_slowness = clampf(sqrt(data.height), 0.7, 2.0)
	if data.model != null:
		_size = data.size
		var model := data.model.instantiate()
		var poses := model.get_children()
		poses.sort_custom(func(a: Node, b: Node) -> bool: return String(a.name) < String(b.name))
		for pose: Node in poses:
			if pose.name.begins_with(GRAFT):
				_grafts[String(pose.name)] = (pose as MeshInstance3D).mesh
				continue
			_pose_names.append(pose.name)
			_plain.append((pose as MeshInstance3D).mesh)
			_add_pose(
				String(pose.name).get_slice("_", 0), (pose as MeshInstance3D).mesh,
				BuildingLook.moving_material(data.color))
		_fills_the_wait = _motions["idle"].y > 1
		model.free()
	counts.resize(_meshes.size())
	if shade != null:
		_spots = shade.add_spots(data.height)
		_spot_size = (
			data.get("radius") * CrowdShade.REACH + CrowdShade.FURTHER) * PIXELS_PER_CELL


## Add to the look what the upgrades that were made bring.
func show_grafts(upgrades: Array) -> void:
	for pose: int in range(_plain.size()):
		var whole: ArrayMesh = null
		for upgrade: UnitUpgradeData in upgrades:
			var graft: Mesh = _grafts.get(GRAFT + upgrade.graft + "_" + _pose_names[pose])
			if graft == null:
				continue
			if whole == null:
				whole = ArrayMesh.new()
				_copy_surfaces(_plain[pose], whole)
			_copy_surfaces(graft, whole)
		_meshes[pose].mesh = _plain[pose] if whole == null else whole


## One material draws all surfaces; see _add_pose.
static func _copy_surfaces(from: Mesh, to: ArrayMesh) -> void:
	for i: int in range(from.get_surface_count()):
		to.add_surface_from_arrays(
			Mesh.PRIMITIVE_TRIANGLES, from.surface_get_arrays(i), [], {},
			(from as ArrayMesh).surface_get_format(i))


## What it looks like now when it stands still, grafts included, and what draws it.
func shown_idle_mesh() -> Mesh:
	return _meshes[pose_of("idle", 0.0)].mesh


func material() -> Material:
	return (get_child(0) as MultiMeshInstance3D).material_override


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
	multimesh.use_custom_data = true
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
	var now := Time.get_ticks_msec() * 0.001
	if not get_tree().paused:
		_clock += now - _looked_at
	_looked_at = now
	counts.fill(0)


## The number of a pose. rounds is how many times it went through the motion, of which only the
## fraction counts. A model that lacks the motion stands still.
func pose_of(motion: String, rounds: float) -> int:
	var poses: Vector2i = _motions.get(motion, _motions["idle"])
	return poses.x + int(fposmod(rounds, 1.0) * poses.y) % poses.y


## The pose of somebody who has nothing to do. who is any number that it keeps, so that not
## everybody does the same at once. In a shield wall it does "guard" and "jab" instead of "idle"
## and "attack", if its model has those.
func pose_of_idle(who: float, is_walled: bool = false) -> int:
	return pose_of("guard" if is_walled and _motions.has("guard") else "idle", _clock / IDLE_TIME + who * 0.37)


## The pose of somebody who fights. A blow is quick however long the wait for the next one is:
## it lands, the limb comes back, and just before the next one it is drawn back.
func pose_of_attack(weapon: Weapon, who: float, is_walled: bool = false) -> int:
	if weapon.is_ready() and weapon.winding <= 0.0:
		return pose_of_idle(who, is_walled)
	var since := weapon.since_attack()
	if _fills_the_wait:
		# A sweep lands wind_up after it was begun.
		return pose_of(
			"jab" if is_walled and _motions.has("jab") else "attack", (since - weapon.ability.wind_up) / maxf(weapon.ability.interval, 0.01))
	if weapon.ability.is_sweep():
		# It swings back while the ground is marked.
		if weapon.winding > 0.0:
			return pose_of("attack", lerpf(AT_REST, 0.999, 1.0 - weapon.winding / weapon.ability.wind_up))
		since -= weapon.ability.wind_up
		if since < BACK_TIME * _slowness:
			return pose_of("attack", AT_REST * since / (BACK_TIME * _slowness))
		return pose_of_idle(who)
	if since < BACK_TIME * _slowness:
		return pose_of("attack", AT_REST * since / (BACK_TIME * _slowness))
	var swing := minf(SWING_TIME * _slowness, weapon.ability.interval * LONGEST_SWING)
	if weapon.cooldown < swing:
		return pose_of("attack", lerpf(AT_REST, 0.999, 1.0 - weapon.cooldown / swing))
	return pose_of_idle(who)


## The motion that a pose belongs to.
func motion_of(pose: int) -> String:
	for motion: String in _motions:
		if pose >= _motions[motion].x and pose < _motions[motion].x + _motions[motion].y:
			return motion
	return ""


## Once everybody is counted.
func make_room() -> void:
	if _spots != null:
		var everybody := 0
		for count: int in counts:
			everybody += count
		if everybody > _spots.instance_count:
			_spots.instance_count = everybody * 2 + 16
			_spot_numbers.resize(_spots.instance_count * SPOT_NUMBERS)
		_spots.visible_instance_count = everybody
		_spot_count = 0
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


## What Swarm has to know to pick the poses of this type and to place everybody. It must do the same
## as pose_of, pose_of_idle, pose_of_attack, put and put_flying.
func described() -> Dictionary:
	var idle: Vector2i = _motions["idle"]
	var walk: Vector2i = _motions.get("walk", idle)
	var attack: Vector2i = _motions.get("attack", idle)
	return {
		"idle": idle.x, "idles": idle.y, "walk": walk.x, "walks": walk.y, "attack": attack.x,
		"attacks": attack.y, "fills": _fills_the_wait, "back": BACK_TIME * _slowness,
		"swing": SWING_TIME * _slowness, "scale": _size, "middle": _middle, "height": _height,
		"radius": _radius, "poses": _meshes.size(),
	}


## Draw all natives of this type that Swarm.look found, in place of begin to finish.
func draw(swarm: Swarm, kind: int) -> void:
	counts = swarm.counts(kind)
	var rooms := PackedInt32Array()
	for pose: int in range(counts.size()):
		rooms.append(_make_room_in(_meshes[pose], counts[pose]))
	var numbers := swarm.buffers(kind, rooms)
	var everybody := 0
	for pose: int in range(counts.size()):
		everybody += counts[pose]
		if counts[pose] > 0:
			_meshes[pose].buffer = numbers[pose]
	if _spots != null:
		var room := _make_room_in(_spots, everybody)
		if everybody > 0:
			_spots.buffer = swarm.spots(kind, _spot_size, PIXELS_PER_CELL, room)


## Returns how many there is room for now.
static func _make_room_in(multimesh: MultiMesh, count: int) -> int:
	if count > multimesh.instance_count:
		# Some extra, because changing the size takes longer.
		multimesh.instance_count = count * 2 + 16
	multimesh.visible_instance_count = count
	return multimesh.instance_count


## Upright, with +Z, the front of a model, in the direction it faces. One can be larger or
## smaller than others of its type. harm goes from 0 to 1, and pattern is any number that it keeps.
func put(
		pose: int, x: float, y: float, z: float, facing: Vector3, size: float = 1.0,
		harm: float = 0.0, pattern: float = 0.0) -> void:
	var scaled := _size * size
	var ahead_x := facing.x * scaled
	var ahead_z := facing.z * scaled
	var i := counts[pose] * NUMBERS
	counts[pose] += 1
	var out := _numbers[pose]
	out[i] = ahead_z
	out[i + 2] = ahead_x
	out[i + 3] = x
	out[i + 5] = scaled
	out[i + 7] = y + _middle * size
	out[i + 8] = -ahead_x
	out[i + 10] = ahead_z
	out[i + 11] = z
	out[i + 12] = harm
	out[i + 13] = pattern
	out[i + 14] = _native
	if _spots != null:
		var j := _spot_count * SPOT_NUMBERS
		_spot_count += 1
		_spot_numbers[j] = _spot_size * size
		_spot_numbers[j + 3] = x * PIXELS_PER_CELL
		_spot_numbers[j + 5] = _spot_size * size
		_spot_numbers[j + 7] = z * PIXELS_PER_CELL


## The same for one that an explosion throws: high above the ground, and turned over.
func put_flying(
		pose: int, at: Vector3, flight: Flight, facing: Vector3, size: float = 1.0,
		harm: float = 0.0, pattern: float = 0.0) -> void:
	var i := counts[pose] * NUMBERS
	put(pose, at.x, at.y, at.z, facing, size, harm, pattern)
	if flight.tilt == 0.0:
		_numbers[pose][i + 7] += flight.height
		return
	var scaled := _size * size
	var turn := Basis(Vector3.UP.cross(flight.way).normalized(), flight.tilt)
	var up := turn.y
	var ahead := turn * facing
	var side := turn * Vector3(facing.z, 0.0, -facing.x)
	# It turns around its middle, which lies lower when it does.
	var middle := lerpf(_radius, _height * 0.5, absf(up.y)) * size + flight.height
	var origin := at + Vector3.UP * middle + up * (_middle - _height * 0.5) * size
	var out := _numbers[pose]
	for row: int in range(3):
		out[i + row * 4] = side[row] * scaled
		out[i + row * 4 + 1] = up[row] * scaled
		out[i + row * 4 + 2] = ahead[row] * scaled
		out[i + row * 4 + 3] = origin[row]


## Hand it all to the graphics card in one go, which is much faster than one by one.
func finish() -> void:
	for pose: int in range(counts.size()):
		if counts[pose] > 0:
			_meshes[pose].buffer = _numbers[pose]
	if _spot_count > 0:
		_spots.buffer = _spot_numbers
