## WalkerLegs — lets a building that walks stand and step on the legs of its model. Looks only.
## BuildingLook makes one if the model has them, and updates it every frame.
##
## The model has these parts: "trunk", which everything but the legs belongs to, and for each leg
## "thigh_N", "shin_N" and "foot_N", with their pivots where the joints are at rest. A thigh and a
## shin point straight down from their pivot, with their outer side towards +Z. Legs that stand
## diagonally across from each other step together: 1 and 4, and 2 and 3.
##
## The settings below are for legs as long as LENGTH, and grow with them.
##
## A foot stays where it stands until the body has left it behind, and then steps ahead. So feet
## never slide, whichever way the building goes. Where it stays, it sits down and braces itself.
class_name WalkerLegs
extends RefCounted

## How far a foot is left behind before it steps, and how much is left when it stands.
const LENGTH: float = 1.54
const STRIDE: float = 0.42
const AT_REST: float = 0.03
const STEP_TIME: float = 0.26       # seconds; less for those in a hurry
const STEP_HEIGHT: float = 0.34
## How far the body sits down where it stays, how much higher it is on its way, and how much it
## dips with every step.
const SIT: float = -0.20
const RISE: float = 0.46
const DIP: float = 0.07
const LEAN: float = 0.05            # radians
const TURN_SPEED: float = 2.4       # radians per second
## How far the body drops when it stamps on the ground, and how long until it is up again.
const STOMP_DROP: float = 0.32
const STOMP_TIME: float = 0.45


class Leg:
	var thigh: Node3D
	var shin: Node3D
	var foot: Node3D
	var upper: float
	var lower: float
	## In the space of the trunk, and of the model.
	var hip: Vector3
	var rest: Vector3
	## In the world: where the foot is, and where its step began. step_left is 0 on the ground.
	var at: Vector3
	var from: Vector3
	var step_left: float = 0.0
	var pair: int


var _model: Node3D = null
var _trunk: Node3D = null
var _legs: Array[Leg] = []
## Where the trunk was modeled, and how long the legs are compared to LENGTH.
var _seat := Vector3.ZERO
var _size: float = 1.0
var _step_time: float = STEP_TIME
var _stomp_left: float = 0.0
var _is_walking: bool = false
## How the model is turned while it stands.
var _stand: float = 0.0
## False while it stands and has nothing to do.
var _is_moving: bool = false
var _last := Vector3.ZERO
var _velocity := Vector3.ZERO
var _rise: float = 0.0
var _lean: float = 0.0
## How the ground below its feet slopes, along X and Z of the model, and how high it is there.
var _slope := Vector3.ZERO
## The pair that stepped last.
var _last_pair: int = 1


## The legs of a model, or null if it has none.
static func of(model: Node3D) -> WalkerLegs:
	if not model.has_node("thigh_1"):
		return null
	var result := WalkerLegs.new()
	result._model = model
	result._trunk = model.get_node("trunk")
	result._seat = result._trunk.position
	result._stand = model.rotation.y
	var i := 1
	while model.has_node("thigh_%d" % i):
		var leg := Leg.new()
		leg.thigh = model.get_node("thigh_%d" % i)
		leg.shin = model.get_node("shin_%d" % i)
		leg.foot = model.get_node("foot_%d" % i)
		leg.hip = leg.thigh.position - result._seat
		leg.rest = leg.foot.position
		leg.upper = leg.thigh.position.distance_to(leg.shin.position)
		leg.lower = leg.shin.position.distance_to(leg.rest)
		leg.pair = 0 if i % 4 < 2 else 1
		result._legs.append(leg)
		i += 1
	result._size = (result._legs[0].upper + result._legs[0].lower) / LENGTH
	result._sit_down()
	for leg: Leg in result._legs:
		result._bend(leg, leg.rest)
	return result


## It sets off, or stays from now on.
func walk(is_walking: bool) -> void:
	_is_walking = is_walking
	if is_walking:
		_wake()


## Turn this way, and stand so from now on.
func stand_towards(angle: float) -> void:
	_stand = angle
	_wake()


func is_walking() -> bool:
	return _is_walking


## Come down hard on the ground.
func stomp() -> void:
	_stomp_left = STOMP_TIME
	_wake()


func _wake() -> void:
	if _is_moving:
		return
	_is_moving = true
	_last = _model.global_position
	_velocity = Vector3.ZERO
	for leg: Leg in _legs:
		leg.at = _model.global_transform * leg.rest
		leg.step_left = 0.0


func _sit_down() -> void:
	_trunk.transform = Transform3D(Basis.IDENTITY, _seat + Vector3(0.0, SIT * _size, 0.0))


func update(delta: float) -> void:
	if not _is_moving or delta <= 0.0:
		return
	var here := _model.global_position
	var moved := (here - _last) / delta
	moved.y = 0.0
	_last = here
	_velocity = _velocity.lerp(moved, 1.0 - exp(-10.0 * delta))
	var is_under_way := _is_walking and _velocity.length() > 0.2

	# It looks where it goes, and stands along the grid.
	var heading := _model.rotation.y
	var wanted := roundf(heading / (PI * 0.5)) * PI * 0.5
	if not _is_walking:
		wanted = heading + angle_difference(heading, _stand)
	if is_under_way:
		wanted = atan2(_velocity.x, _velocity.z)
	_model.rotation.y = rotate_toward(heading, wanted, TURN_SPEED * delta)

	var in_air := _step(delta, is_under_way)
	_rise = move_toward(_rise, RISE * _size if _is_walking else 0.0, delta * 1.4)
	_stomp_left = maxf(_stomp_left - delta, 0.0)
	_lean = move_toward(_lean, LEAN if is_under_way else 0.0, delta * 0.3)
	_slope = _slope.lerp(_ground_slope() if _is_walking else Vector3.ZERO, 1.0 - exp(-8.0 * delta))
	_trunk.position.y = (
		_seat.y + SIT * _size + _rise - DIP * (1.0 - in_air) * _rise / RISE + _slope.y
		- STOMP_DROP * _size * pow(_stomp_left / STOMP_TIME, 2.0)
	)
	_trunk.rotation = Vector3(
		_lean - atan(_slope.z), 0.0,
		LEAN * in_air * (1.0 if _last_pair == 0 else -1.0) + atan(_slope.x)
	)
	var to_model := _model.global_transform.affine_inverse()
	for leg: Leg in _legs:
		_bend(leg, to_model * leg.at)

	if not _is_walking and _stomp_left == 0.0 and in_air == 0.0 and _rise == 0.0 and _lean == 0.0 \
			and _slope.length() < 0.01 \
			and is_equal_approx(_model.rotation.y, wanted) and not _wants_step(0, false) \
			and not _wants_step(1, false):
		_is_moving = false
		_sit_down()
		for leg: Leg in _legs:
			_bend(leg, leg.rest)


func _ground_slope() -> Vector3:
	var result := Vector3.ZERO
	var spread := Vector3(0.0, _legs.size(), 0.0)
	for leg: Leg in _legs:
		var spot := _model.global_transform * Vector3(leg.rest.x, 0.0, leg.rest.z)
		var height := Terrain.height_at(spot) - spot.y
		result += Vector3(height * leg.rest.x, height, height * leg.rest.z)
		spread += Vector3(leg.rest.x * leg.rest.x, 0.0, leg.rest.z * leg.rest.z)
	return result / spread


## Move the feet. Returns how high those that step are, from 0 to 1.
func _step(delta: float, is_under_way: bool) -> float:
	var highest := 0.0
	var is_stepping := false
	for leg: Leg in _legs:
		if leg.step_left <= 0.0:
			continue
		leg.step_left = maxf(leg.step_left - delta, 0.0)
		is_stepping = is_stepping or leg.step_left > 0.0
		var share := 1.0 - leg.step_left / _step_time
		var lift := sin(share * PI)
		highest = maxf(highest, lift)
		leg.at = leg.from.lerp(_spot_for(leg, is_under_way), smoothstep(0.0, 1.0, share))
		leg.at.y += lift * STEP_HEIGHT * _size
	if is_stepping:
		return highest
	# One pair after the other, and quick enough that none is left far behind.
	_step_time = minf(STEP_TIME * sqrt(_size), 1.6 * STRIDE * _size / maxf(_velocity.length(), 0.1))
	for pair: int in [1 - _last_pair, _last_pair]:
		if _wants_step(pair, is_under_way):
			_last_pair = pair
			for leg: Leg in _legs:
				if leg.pair == pair:
					leg.from = leg.at
					leg.step_left = _step_time
			break
	return highest


func _wants_step(pair: int, is_under_way: bool) -> bool:
	for leg: Leg in _legs:
		if leg.pair != pair:
			continue
		var off := _model.global_transform * leg.rest - leg.at
		if is_under_way:
			off.y = 0.0
		if off.length() > (STRIDE * _size * 0.5 if is_under_way else AT_REST):
			return true
	return false


## Where a foot that steps should land.
func _spot_for(leg: Leg, is_under_way: bool) -> Vector3:
	var result := _model.global_transform * leg.rest
	if is_under_way:
		result += _velocity.normalized() * STRIDE * _size
	if _is_walking:
		result.y = Terrain.height_at(result) + leg.rest.y
	return result


## Put a leg together, with its foot at a spot in the space of the model.
func _bend(leg: Leg, foot: Vector3) -> void:
	var hip := _trunk.transform * leg.hip
	var line := foot - hip
	var reach := clampf(
		line.length(), absf(leg.upper - leg.lower) * 1.01, (leg.upper + leg.lower) * 0.999
	)
	var down := line.normalized()
	# The knee points up and out.
	var out := Vector3(leg.hip.x, 0.0, leg.hip.z).normalized()
	var side := (out - down * out.dot(down)).normalized()
	var along := (leg.upper * leg.upper - leg.lower * leg.lower + reach * reach) / (2.0 * reach)
	var knee := hip + down * along + side * sqrt(maxf(leg.upper * leg.upper - along * along, 0.0))
	leg.thigh.transform = _hang(hip, knee, side)
	leg.shin.transform = _hang(knee, hip + down * reach, side)
	leg.foot.transform = Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), foot)


## Something that hangs from a joint to the next one, with its outer side facing out.
static func _hang(from: Vector3, to: Vector3, out: Vector3) -> Transform3D:
	var up := (from - to).normalized()
	var ahead := (out - up * out.dot(up)).normalized()
	return Transform3D(Basis(up.cross(ahead), up, ahead), from)
