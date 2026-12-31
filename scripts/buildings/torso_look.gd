## TorsoLook — moves a tower that is a torso with a row of guns for a head, the Gun Tower. The torso turns
## to the target at once, and the waist below it follows late. Within the last few degrees only the guns
## turn, so that the torso doesn't fidget after somebody who walks by. The arms take turns: one punches
## with every barrel that goes off, if it is back by then. With each level of speed one more gun pushes into the
## row, and the others move aside. Looks only; BuildingLook has one if its model has these parts:
##
##   waist                  turns around, and holds everything below
##   turret                 on the waist: the torso, which also leans
##   head                   on the turret: the guns, which turn a little by themselves
##   lane_1, speed_1_lane,
##   ...                    on the head: the guns side by side, each with a barrel that "fire" moves
##   arm_1_..., arm_2_...   on the turret. The movements punch_1 and punch_2 are what each does when a
##                          barrel goes off, and flex_1 and flex_2 what it does when nobody is there
class_name TorsoLook
extends RefCounted

## Radians to each side that the guns turn on the torso: a cone of 5 degrees.
const AIM_REACH: float = deg_to_rad(2.5)
const AIM_SPEED: float = 0.5
## The torso turns this far on its waist, in radians. Beyond that the waist hurries after it.
const TORSO_REACH: float = 0.42
## It turns at once when it fires, and takes the waist along as soon as it would be this far ahead of it.
const MOST_TWIST: float = 0.9
const TORSO_SPEED: float = 1.8          # radians per second, while it only looks around
const WAIST_SPEED: float = 1.5
const WAIST_HURRIES: float = 9.0
## The waist waits so many seconds before it follows, once the torso is this far off the middle.
const WAIST_WAITS: float = 0.35
const OFF_MIDDLE: float = 0.08
## How far the torso leans towards whoever is close, at most.
const LEAN_REACH: float = 0.12

## How wide a gun is. The same as LANE in art/defenses.py.
const LANE: float = 0.18
const LANE_SPEED: float = 0.35
const GROW_TIME: float = 0.45

## A punch takes this share of the time between two shots, and no longer than its movement.
const PUNCH_SHARE: float = 0.9
const ROCK_TIME: float = 0.32
## Seconds between two times that a hand makes a fist while nobody is there, at least and at most.
const FLEX_EVERY := Vector2(1.5, 5.0)

var _waist: Node3D = null
var _torso: Node3D = null
var _head: Node3D = null
var _lanes: Array[Node3D] = []          # in the order that they are added
var _count: int = 0
var _moves: AnimationPlayer = null

var _wanted: float = 0.0                # all of them as seen from the model
var _torso_yaw: float = 0.0
var _waist_yaw: float = 0.0
var _aim := Vector2.ZERO                # of the guns on the torso: yaw and pitch
var _lean: float = 0.0
var _wanted_lean: float = 0.0
var _off_for: float = 0.0
var _is_following: bool = false
var _rock: float = 0.0
var _rock_left: float = 0.0
var _flex_in: float = randf_range(FLEX_EVERY.x, FLEX_EVERY.y)

## What each arm is doing: the name of its movement or "", how far it is and how fast.
var _doing: Array[String] = ["", ""]
var _at: Array[float] = [0.0, 0.0]
var _pace: Array[float] = [1.0, 1.0]
var _next_arm: int = 0
var _barrels_left: Array[float] = []    # seconds until each of the barrels goes off that haven't yet
var _shot_time: float = 0.5


## For a model that has a torso, or null.
static func of(model: Node3D) -> TorsoLook:
	var waist := model.get_node_or_null("waist") as Node3D
	if waist == null or not waist.has_node("turret/head"):
		return null
	var result := TorsoLook.new()
	result._waist = waist
	result._torso = waist.get_node("turret")
	result._head = result._torso.get_node("head")
	result._moves = model.get_node("AnimationPlayer")
	result._lanes.append(result._head.get_node("lane_1"))
	while result._head.has_node("speed_%d_lane" % result._lanes.size()):
		result._lanes.append(result._head.get_node("speed_%d_lane" % result._lanes.size()))
	result.show_level(0, true)
	return result


## It has a gun more with every level of speed. at_once is for one that isn't seen changing.
func show_level(speed: int, at_once: bool) -> void:
	var before := _count
	_count = mini(1 + speed, _lanes.size())
	for i: int in range(_lanes.size()):
		_lanes[i].visible = i < _count
		if at_once or i >= before:
			_lanes[i].position.x = _stand_of(i)
			_lanes[i].scale = Vector3.ONE * (1.0 if at_once else 0.01)


## Where a gun belongs in the row. They are added on the right and on the left by turns, so two that go
## off one after the other are on different sides.
func _stand_of(i: int) -> float:
	@warning_ignore("integer_division")
	var from_first := (i + 1) / 2 * (1 if i % 2 == 1 else -1)
	return (from_first - (0.5 if _count % 2 == 0 else 0.0)) * LANE


## Turn to a spot in the world and fire there. gap is how many seconds after each other the barrels go
## off, time how long until the next shot, and rock how many degrees it throws the torso back.
func shoot_at(spot: Vector3, gap: float, time: float, rock: float) -> void:
	var way := spot - _head.global_position
	var flat := Vector2(way.x, way.z).length()
	_wanted = atan2(way.x, way.z) - (_waist.get_parent() as Node3D).global_rotation.y
	var drop := atan2(_head.global_position.y - Terrain.ground_height(spot), maxf(flat, 0.1))
	_wanted_lean = clampf(drop - AIM_REACH, 0.0, LEAN_REACH)
	# At once, so that the shot comes out of the barrel.
	_torso_yaw += _beyond_aim()
	var twist := angle_difference(_waist_yaw, _torso_yaw)
	_waist_yaw += twist - clampf(twist, -MOST_TWIST, MOST_TWIST)
	_aim = Vector2(
		clampf(angle_difference(_torso_yaw, _wanted), -AIM_REACH, AIM_REACH),
		clampf(drop - _lean, -AIM_REACH, AIM_REACH))
	_rock = deg_to_rad(rock)
	_rock_left = ROCK_TIME
	_shot_time = time
	_barrels_left.clear()
	for i: int in range(_count):
		_barrels_left.append(gap * i)
	_place()


## Look somewhere without a target, as an angle of the model.
func look_to(yaw: float) -> void:
	_wanted = yaw
	_wanted_lean = 0.0


## How far the target is outside of what the guns reach without the torso.
func _beyond_aim() -> float:
	var off := angle_difference(_torso_yaw, _wanted)
	return off - clampf(off, -AIM_REACH, AIM_REACH)


## is_calm is true if it hasn't shot for a while. After the movements of the model, because the arms
## have some of their own.
func update(delta: float, is_calm: bool) -> void:
	_turn(delta)
	_rock_left = maxf(_rock_left - delta, 0.0)
	for i: int in range(_lanes.size()):
		var lane := _lanes[i]
		lane.position.x = move_toward(lane.position.x, _stand_of(i) if i < _count else lane.position.x, LANE_SPEED * delta)
		lane.scale = Vector3.ONE * minf(lane.scale.x + delta / GROW_TIME, 1.0)
	_move_arms(delta, is_calm)
	_place()


func _turn(delta: float) -> void:
	_torso_yaw = rotate_toward(_torso_yaw, _torso_yaw + _beyond_aim(), TORSO_SPEED * delta)
	_aim.x = move_toward(
		_aim.x, clampf(angle_difference(_torso_yaw, _wanted), -AIM_REACH, AIM_REACH), AIM_SPEED * delta)
	_lean = move_toward(_lean, _wanted_lean, 0.4 * delta)
	var off := angle_difference(_waist_yaw, _torso_yaw)
	if absf(off) > OFF_MIDDLE:
		_off_for += delta
		_is_following = _is_following or _off_for >= WAIST_WAITS
	elif absf(off) < OFF_MIDDLE * 0.15:
		_is_following = false
		_off_for = 0.0
	if absf(off) > TORSO_REACH:
		_waist_yaw = rotate_toward(_waist_yaw, _torso_yaw, minf(WAIST_HURRIES * delta, absf(off) - TORSO_REACH + 0.01))
	elif _is_following:
		_waist_yaw = rotate_toward(_waist_yaw, _torso_yaw, minf(WAIST_SPEED, absf(off) * 5.0 + 0.1) * delta)


func _move_arms(delta: float, is_calm: bool) -> void:
	for i: int in range(_barrels_left.size()):
		_barrels_left[i] -= delta
	while not _barrels_left.is_empty() and _barrels_left[0] <= 0.0:
		_barrels_left.pop_front()
		if not _doing[_next_arm].begins_with("punch"):
			var punch := "punch_%d" % (_next_arm + 1)
			_begin(_next_arm, punch, maxf(1.0, _length_of(punch) / maxf(_shot_time * PUNCH_SHARE, 0.05)))
			_next_arm = 1 - _next_arm
	_flex_in -= delta
	if is_calm and _flex_in <= 0.0:
		_flex_in = randf_range(FLEX_EVERY.x, FLEX_EVERY.y)
		var arm := randi() % 2
		if _doing[arm] == "":
			_begin(arm, "flex_%d" % (arm + 1), randf_range(0.8, 1.1))
	for arm: int in range(2):
		if _doing[arm] == "":
			continue
		_at[arm] += delta * _pace[arm]
		var length := _length_of(_doing[arm])
		_pose(arm, minf(_at[arm], length))
		if _at[arm] >= length:
			_doing[arm] = ""


func _begin(arm: int, movement: String, pace: float) -> void:
	_doing[arm] = movement
	_at[arm] = 0.0
	_pace[arm] = pace


func _length_of(movement: String) -> float:
	return _moves.get_animation(movement).length


## Put one arm the way it is this many seconds into what it does. The player of the model can only do
## one movement at a time, and that is the recoil.
func _pose(arm: int, at: float) -> void:
	var movement := _moves.get_animation(_doing[arm])
	var mine := "arm_%d_" % (arm + 1)
	var root := _moves.get_node(_moves.root_node)
	for track: int in range(movement.get_track_count()):
		var path := movement.track_get_path(track)
		if movement.track_get_type(track) == Animation.TYPE_ROTATION_3D and (
			String(path.get_name(path.get_name_count() - 1)).begins_with(mine)
		):
			(root.get_node(path) as Node3D).quaternion = movement.rotation_track_interpolate(track, at)


func _place() -> void:
	_waist.rotation.y = _waist_yaw
	var back := pow(_rock_left / ROCK_TIME, 2.0)
	_torso.rotation = Vector3(_lean - _rock * back, angle_difference(_waist_yaw, _torso_yaw), 0.0)
	_head.rotation = Vector3(_aim.y, _aim.x, 0.0)
