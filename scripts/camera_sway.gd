## CameraSway — makes the camera hang in the air like a drone: it leans into a movement, and
## swings a few times where it stops until it is still. CameraRig feeds it where the view goes
## and adds the result to the camera, so whatever asks the camera for the ground under the
## cursor gets the right answer while it swings too. How much there is, is in Settings.
class_name CameraSway
extends RefCounted

## Swings per second, and how much of each swing is lost. At 1 there would be none.
const RATE: float = 1.15
const DAMPING: float = 0.30
## How far a change of speed throws the camera, as a share of that speed.
const THROW: float = 0.8
## Faster changes than this don't throw it further, such as a jump over the whole map. In
## distances to the ground per second.
const FASTEST: float = 1.4
## Turning and zooming count as so much movement to the side and upwards.
const TURN_SHARE: float = 0.30
const ZOOM_SHARE: float = 0.35
## How far it leans for being thrown by the distance to the ground, in radians.
const ROLL: float = 0.60
const PITCH: float = 0.35
## Letting go of the ground throws the camera by how fast it was dragged in about this time
## before, in seconds.
const HAND_MEMORY: float = 0.15
const STEP: float = 1.0 / 120.0
## Closer to rest than this, it is still.
const STILL: float = 0.00005

## How far off it is, to the right, upwards and ahead, in distances to the ground.
var _offset: Vector3 = Vector3.ZERO
var _speed: Vector3 = Vector3.ZERO
var _last_movement: Vector3 = Vector3.ZERO


## Go on for a frame. The movement is how fast the view goes to the right and ahead, how fast
## it turns and how fast it zooms out, for each second; see movement. While the player holds on
## to the ground it doesn't throw the camera, or the ground would slip away under the cursor.
func advance(delta: float, movement: Vector3, is_held: bool, amount: float) -> void:
	movement = movement.limit_length(FASTEST)
	if is_held:
		# A hand moves in jerks, and often stops right before it lets go.
		_last_movement = _last_movement.lerp(movement, 1.0 - exp(-delta / HAND_MEMORY))
	else:
		_speed -= (movement - _last_movement) * THROW * amount
		_last_movement = movement
	# In small steps, so it swings the same at any frame rate.
	var left := minf(delta, 0.1)
	var pull := pow(TAU * RATE, 2.0)
	var brake := 2.0 * DAMPING * TAU * RATE
	while left > 0.0:
		var step := minf(left, STEP)
		_speed -= (_offset * pull + _speed * brake) * step
		_offset += _speed * step
		left -= step
	if _offset.length() < STILL and _speed.length() < STILL * 10.0 or amount <= 0.0:
		_offset = Vector3.ZERO
		_speed = Vector3.ZERO


## What moved in a frame, as advance needs it. Sizes are in distances to the ground, so that it
## looks the same from any height.
static func movement(
		along: Vector3, yaw: float, turned: float, zoomed: float, distance: float, delta: float
) -> Vector3:
	var flat := Vector3(along.x, 0.0, along.z).rotated(Vector3.UP, -yaw) / distance
	return Vector3(flat.x - turned * TURN_SHARE, zoomed * ZOOM_SHARE, -flat.z) / maxf(delta, 0.0001)


## Lean the camera, and return how far to the right and upwards it is off.
func apply(camera: Camera3D, distance: float) -> Vector2:
	if _offset == Vector3.ZERO:
		return Vector2.ZERO
	camera.rotate_object_local(Vector3.BACK, _offset.x * ROLL)
	camera.rotate_object_local(Vector3.RIGHT, _offset.z * PITCH)
	return Vector2(_offset.x, _offset.y + _offset.z) * distance
