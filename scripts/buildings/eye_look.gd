## EyeLook — moves the eye of a tower that has one: the eyeball looks at the target at once, and the
## steel housing around it follows late, so that the pupil comes back to the middle of the open side.
## Guns stand in the pupil, which widens as they get more. While the tower loads, shutters come down
## over it one after the other. Looks only; BuildingLook has one if its model has these parts:
##
##   housing                turns around, and holds everything below
##   eye                    in the housing: turns freely, up and down too
##   pupil                  on the eye, facing its front. It is made 1 wide, and gets its size here
##   gun_1 to gun_3,
##   speed_1_gun ...        on the eye: the guns, in the order that they are added. Their front is +Z
##   shutter_1 ...          in the housing: turn around X until they cover the eye. The last one goes
##                          furthest down
class_name EyeLook
extends RefCounted

## Radians per second.
const EYE_SPEED: float = 16.0
const HOUSING_SPEED: float = 2.4
## The housing waits so many seconds before it follows, once the eye is this far off the middle.
const HOUSING_WAITS: float = 0.35
const OFF_MIDDLE: float = 0.12
## The eye can't turn further than this in its housing, which then hurries after it.
const EYE_REACH: float = 0.8
const HOUSING_HURRIES: float = 6.5
## How far the eye looks up when it looks straight ahead, so that the player sees into it, and how
## far it turns up and down from there.
const LOOKS_UP: float = 0.2
const PITCH_REACH: float = 0.25

## How large the pupil is, and how far from its middle the guns stand, with three guns and with each
## one more. The sixth pushes the first into the middle.
const PUPILS: Array[float] = [0.160, 0.184, 0.210, 0.240]
const RINGS: Array[float] = [0.078, 0.096, 0.118, 0.146]
const GUNS_IN_RING: int = 5
## How much the pupil throbs while it fires.
const THROB: float = 0.05
## How far a gun reaches in front of where it stands, and how far all come out while they fire, and more
## for each level of range.
const GUN_LENGTH: float = 0.095
const COMES_OUT: float = 0.10
const RANGE_COMES_OUT: float = 0.035
const BARRELS_OUT: float = 0.040
const SPIN_SPEED: float = 26.0
const KICK: float = 0.025

## Radians that each shutter goes further than the one before it, and all of them per second.
const SHUTTER_STEP: float = 0.436
const SHUTTER_SPEED: float = 9.0
## Seconds between two blinks while there is nothing to do, at least and at most, and how long one is.
const IDLE_BLINK := Vector2(2.5, 7.0)
const IDLE_BLINK_TIME: float = 0.6
## The same for looking somewhere else.
const IDLE_LOOK := Vector2(0.5, 2.2)
const FIRING_TIME: float = 0.25

var _housing: Node3D = null
var _eye: Node3D = null
var _pupil: Node3D = null
var _guns: Array[Node3D] = []
var _stands: Array[Vector2] = []        # where each gun is now on the pupil
var _depth: float = 0.0                 # of the pupil, seen from the middle of the eye
var _shutters: Array[Node3D] = []

var _count: int = 3
var _range: int = 0
var _pupil_size: float = PUPILS[0]
var _grows: float = 0.0                 # how fast that changes
var _yaw: float = 0.0                   # of the eye and the housing, as seen from the model
var _pitch: float = 0.0
var _wanted := Vector2.ZERO             # yaw and pitch
var _housing_yaw: float = 0.0
var _off_for: float = 0.0
var _is_following: bool = false
var _closed: float = 0.0                # radians that the shutters have come down
var _loads_for: float = 0.0             # seconds until it is open again
var _firing: float = 0.0
var _out: float = 0.0
var _spin: float = 0.0
var _shots: int = 0
var _clock: float = 0.0
var _blink_in: float = randf_range(IDLE_BLINK.x, IDLE_BLINK.y)
var _look_in: float = 0.0


## For a model that has an eye, or null.
static func of(model: Node3D) -> EyeLook:
	var housing := model.get_node_or_null("housing") as Node3D
	if housing == null or not housing.has_node("eye"):
		return null
	var result := EyeLook.new()
	result._housing = housing
	result._eye = housing.get_node("eye")
	result._pupil = result._eye.get_node("pupil")
	result._depth = result._pupil.position.z
	for name: String in ["gun_1", "gun_2", "gun_3", "speed_1_gun", "speed_2_gun", "speed_3_gun"]:
		result._guns.append(result._eye.get_node(name))
	while housing.has_node("shutter_%d" % (result._shutters.size() + 1)):
		result._shutters.append(housing.get_node("shutter_%d" % (result._shutters.size() + 1)))
	result.show_levels(0, 0)
	result._pupil_size = PUPILS[0]
	for i: int in range(result._guns.size()):
		result._stands.append(result._stand_of(i))
	result._place()
	return result


## It has a gun more with every level of speed, and they are longer with every level of range.
func show_levels(speed: int, far: int) -> void:
	_count = PUPILS.size() - 1 + mini(speed, PUPILS.size() - 1)
	_range = far


## Look at a spot in the world and fire there.
func shoot_at(spot: Vector3) -> void:
	_look_at(spot)
	_firing = FIRING_TIME
	_shots += 1


func _look_at(spot: Vector3) -> void:
	var way := spot - _housing.global_position
	var parent := _housing.get_parent() as Node3D
	way = parent.global_basis.orthonormalized().inverse() * Vector3(way.x, 0.0, way.z)
	var drop := _housing.global_position.y - Terrain.ground_height(spot)
	_wanted = Vector2(atan2(way.x, way.z), -atan2(drop, maxf(way.length(), 0.1)))


## Close, and be open again after so many seconds.
func blink(seconds: float) -> void:
	_loads_for = seconds


## Where the next shots of a salvo come from, in the world: a barrel of each gun in turn.
func muzzles(count: int) -> PackedVector3Array:
	var result := PackedVector3Array()
	for i: int in range(count):
		var gun := _guns[(_shots * count + i) % _count]
		# The barrel that is on top is another one each time, so that the stream winds.
		var turn := (_shots + i) * TAU / 6.0
		result.append(gun.global_transform * Vector3(
			cos(turn) * BARRELS_OUT, sin(turn) * BARRELS_OUT, GUN_LENGTH))
	return result


## is_calm is true if it hasn't shot for a while.
func update(delta: float, is_calm: bool) -> void:
	_clock += delta
	_firing = maxf(_firing - delta, 0.0)
	if is_calm:
		_look_around(delta)
	_turn(delta)
	_move_shutters(delta)
	_move_pupil(delta)
	_place()


## Nobody is there. It looks here and there, and blinks as eyes do.
func _look_around(delta: float) -> void:
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = randf_range(IDLE_LOOK.x, IDLE_LOOK.y)
		_wanted = Vector2(_housing_yaw + randf_range(-0.6, 0.6), randf_range(-0.35, 0.05))
		if randf() < 0.2:
			_wanted.x += randf_range(-1.5, 1.5)
	_blink_in -= delta
	if _blink_in <= 0.0:
		_blink_in = randf_range(IDLE_BLINK.x, IDLE_BLINK.y)
		blink(IDLE_BLINK_TIME)


func _turn(delta: float) -> void:
	_yaw = rotate_toward(_yaw, _wanted.x, EYE_SPEED * delta)
	var up := clampf(_wanted.y + LOOKS_UP, -PITCH_REACH, PITCH_REACH)
	_pitch = move_toward(_pitch, up, EYE_SPEED * 0.5 * delta)
	var off := angle_difference(_housing_yaw, _yaw)
	if absf(off) > OFF_MIDDLE:
		_off_for += delta
		_is_following = _is_following or _off_for >= HOUSING_WAITS
	elif absf(off) < OFF_MIDDLE * 0.15:
		_is_following = false
		_off_for = 0.0
	if absf(off) > EYE_REACH:
		_housing_yaw = rotate_toward(_housing_yaw, _yaw, HOUSING_HURRIES * delta)
	elif _is_following:
		_housing_yaw = rotate_toward(
			_housing_yaw, _yaw, minf(HOUSING_SPEED, absf(off) * 5.0 + 0.1) * delta)


## They all come down together, and each stays behind where it belongs.
func _move_shutters(delta: float) -> void:
	_loads_for = maxf(_loads_for - delta, 0.0)
	var most := SHUTTER_STEP * _shutters.size()
	var is_closing := _loads_for > most / SHUTTER_SPEED
	_closed = move_toward(_closed, most if is_closing else 0.0, SHUTTER_SPEED * delta)


func _move_pupil(delta: float) -> void:
	# It swings a little beyond its new size, as if it were startled.
	var wanted := PUPILS[_count - PUPILS.size() + 1]
	if _firing > 0.0:
		wanted *= 1.0 + THROB * sin(_clock * 38.0)
	elif _closed > 0.0:
		wanted *= 0.93
	_grows += ((wanted - _pupil_size) * 260.0 - _grows * 16.0) * minf(delta, 0.03)
	_pupil_size += _grows * minf(delta, 0.03)
	# The guns are inside before the first shutter reaches them.
	var out := COMES_OUT + RANGE_COMES_OUT * _range if _firing > 0.0 and _loads_for == 0.0 else 0.0
	_out = move_toward(_out, out, delta * (2.4 if out > _out else 3.5))
	_spin += SPIN_SPEED * delta * (1.0 if _firing > 0.0 else 0.12)
	for i: int in range(_guns.size()):
		_stands[i] = _stands[i].lerp(_stand_of(i), minf(delta * 7.0, 1.0))


## Where a gun belongs on the pupil.
func _stand_of(i: int) -> Vector2:
	var ring := RINGS[_count - PUPILS.size() + 1]
	var in_ring := _count
	if _count > GUNS_IN_RING:
		if i == 0:
			return Vector2.ZERO
		in_ring -= 1
		i -= 1
	if i >= in_ring:
		return Vector2.ZERO
	return Vector2.UP.rotated(-TAU * i / in_ring) * -ring


func _place() -> void:
	_housing.rotation.y = _housing_yaw
	_eye.rotation = Vector3(
		-_pitch, clampf(angle_difference(_housing_yaw, _yaw), -EYE_REACH, EYE_REACH), 0.0)
	_pupil.scale = Vector3(_pupil_size, _pupil_size, 1.0)
	for i: int in range(_guns.size()):
		var kick := KICK if _firing > 0.0 and (_shots + i) % 2 == 0 else 0.0
		_guns[i].position = Vector3(_stands[i].x, _stands[i].y, _depth + _out - kick)
		_guns[i].rotation.z = _spin * (1.0 if i % 2 == 0 else -1.0)
	for i: int in range(_shutters.size()):
		_shutters[i].rotation.x = minf(_closed, SHUTTER_STEP * (i + 1))
