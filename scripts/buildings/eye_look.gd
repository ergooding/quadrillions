## EyeLook — moves the eye of a tower that has one: the eyeball looks at the target at once, and the
## steel housing around it follows late, so that the pupil comes back to the middle of the open side.
## Guns stand in sockets of the pupil, like the seeds of a lotus, all in one ring. With each one more the
## eye shuts, and opens with a wider pupil and a narrower iris. While the tower loads, shutters come down
## over it one after the other. Looks only; BuildingLook has one if its model has these parts:
##
##   housing                turns around, and holds everything below
##   eye                    in the housing: turns freely, up and down too
##   pupil_3 to pupil_6     on the eye, facing its front: one for each number of guns, with their sockets
##   iris_3 to iris_6       what each of them leaves of the iris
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

## How far from the middle of the pupil the guns stand, with three guns and with each one more. The
## pupils in art/defenses.py have their sockets there.
const RINGS: Array[float] = [0.082, 0.102, 0.124, 0.150]
const FEWEST: int = 3
## How much the pupil throbs while it fires, and how small it is when the eye opens with a new one.
const THROB: float = 0.03
const STARTLED: float = 0.86
## How far a gun reaches in front of where it stands, and how deep in the pupil that is. While they
## fire, all come forward a little, but never out of their sockets.
const GUN_LENGTH: float = 0.095
const STANDS_IN: float = 0.108
const COMES_OUT: float = 0.014
const BARRELS_OUT: float = 0.040
const SPIN_SPEED: float = 26.0
const KICK: float = 0.012

## Radians that each shutter goes further than the one before it, and all of them per second.
const SHUTTER_STEP: float = 0.436
const SHUTTER_SPEED: float = 9.0
## Seconds between two blinks while there is nothing to do, at least and at most, and how long one is.
const IDLE_BLINK := Vector2(2.5, 7.0)
const IDLE_BLINK_TIME: float = 0.6
## The same for looking somewhere else.
const IDLE_LOOK := Vector2(0.5, 2.2)
## How long it shuts for one more gun.
const CHANGE_TIME: float = 0.9
const FIRING_TIME: float = 0.25

var _housing: Node3D = null
var _eye: Node3D = null
var _pupils: Array[Node3D] = []
var _irises: Array[Node3D] = []
var _guns: Array[Node3D] = []
var _depth: float = 0.0                 # of the pupil, seen from the middle of the eye
var _shutters: Array[Node3D] = []

var _count: int = 0                     # of its guns, and how many it is about to have
var _next_count: int = FEWEST
var _pupil_size: float = 1.0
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
	for i: int in range(RINGS.size()):
		result._pupils.append(result._eye.get_node("pupil_%d" % (FEWEST + i)))
		result._irises.append(result._eye.get_node("iris_%d" % (FEWEST + i)))
	result._depth = result._pupils[0].position.z
	for name: String in ["gun_1", "gun_2", "gun_3", "speed_1_gun", "speed_2_gun", "speed_3_gun"]:
		result._guns.append(result._eye.get_node(name))
	while housing.has_node("shutter_%d" % (result._shutters.size() + 1)):
		result._shutters.append(housing.get_node("shutter_%d" % (result._shutters.size() + 1)))
	result._change()
	result._place()
	return result


## It has a gun more with every level of speed. at_once is for one that isn't seen changing.
func show_level(speed: int, at_once: bool) -> void:
	_next_count = FEWEST + mini(speed, RINGS.size() - 1)
	if at_once or _next_count == _count:
		_change()
	else:
		_show_guns()
		_loads_for = maxf(_loads_for, CHANGE_TIME)


func _change() -> void:
	_count = _next_count
	for i: int in range(RINGS.size()):
		_pupils[i].visible = i == _count - FEWEST
		_irises[i].visible = i == _count - FEWEST
	_show_guns()


func _show_guns() -> void:
	for i: int in range(_guns.size()):
		_guns[i].visible = i < _count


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
	if _next_count != _count and _closed >= most:
		_change()
		_pupil_size = STARTLED


func _move_pupil(delta: float) -> void:
	# It swings a little beyond its new size, as if it were startled, but waits for the shutters.
	if _closed < SHUTTER_STEP * _shutters.size():
		var wanted := 1.0 + (THROB * sin(_clock * 38.0) if _firing > 0.0 else 0.0)
		var step := minf(delta, 0.03)
		_grows += ((wanted - _pupil_size) * 260.0 - _grows * 16.0) * step
		_pupil_size = minf(_pupil_size + _grows * step, 1.0 + THROB * 1.5)
	_out = move_toward(_out, COMES_OUT if _firing > 0.0 and _loads_for == 0.0 else 0.0, delta * 0.3)
	_spin += SPIN_SPEED * delta * (1.0 if _firing > 0.0 else 0.12)


## Where a gun belongs on the pupil. The first is on top.
func _stand_of(i: int) -> Vector2:
	return Vector2(0.0, RINGS[_count - FEWEST] * _pupil_size).rotated(-TAU * i / _count)


func _place() -> void:
	_housing.rotation.y = _housing_yaw
	_eye.rotation = Vector3(
		-_pitch, clampf(angle_difference(_housing_yaw, _yaw), -EYE_REACH, EYE_REACH), 0.0)
	_pupils[_count - FEWEST].scale = Vector3(_pupil_size, _pupil_size, 1.0)
	for i: int in range(_count):
		var stand := _stand_of(i)
		var kick := KICK if _firing > 0.0 and (_shots + i) % 2 == 0 else 0.0
		_guns[i].position = Vector3(stand.x, stand.y, _depth - STANDS_IN + _out - kick)
		_guns[i].rotation.z = _spin * (1.0 if i % 2 == 0 else -1.0)
	for i: int in range(_shutters.size()):
		_shutters[i].rotation.x = minf(_closed, SHUTTER_STEP * (i + 1))
