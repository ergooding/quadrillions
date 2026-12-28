## Flight — the movement of one native, unit or member of a squad that was thrown, from the
## push until it is back on its feet. Whoever owns it keeps the position and moves it with
## move every physics frame, and leaves it alone otherwise.
##
## It falls, bounces, slides, lies for a moment and gets up. It never gets into or over
## anything that closes the way, neither buildings nor cliffs: it bounces off. So nobody
## leaves the part of a maze they were in. It only looks at the cells beside it, so that
## hundreds can fly at once.
class_name Flight
extends RefCounted

const GRAVITY: float = 20.0
## No faster than this, so that nothing gets past a cell without looking at it.
const TOP_SPEED: float = 14.0
## What is left of the speed after hitting the ground, upwards and along it, and a wall.
const BOUNCE: float = 0.32
const SKID: float = 0.6
const OFF_WALL: float = 0.35
## A slower fall than this doesn't bounce.
const LEAST_BOUNCE: float = 3.5
## How fast sliding ends, in units/second per second.
const FRICTION: float = 14.0
## Only who is thrown up faster than this tumbles. Others slide on their feet.
const TUMBLES_FROM: float = 3.0
## Seconds that it lies there, and that getting up takes.
const LIES: float = 0.35
const GETS_UP: float = 0.3
## Seconds after getting up in which it can't be thrown again. Otherwise a few Mortars could
## keep a swarm off its feet forever.
const BRACED: float = 2.0
## The dead lie a little longer and then sink into the ground.
const DEAD_LIES: float = 1.6
const DEAD_SINKS: float = 1.2
const SINK_SPEED: float = 0.5

## Along the ground, and upwards.
var velocity: Vector3 = Vector3.ZERO
## How high above the ground it is.
var height: float = 0.0
## Which way it was thrown, and how far it has turned over that way, in radians.
var way: Vector3 = Vector3.ZERO
var tilt: float = 0.0

## The room it keeps to whatever closes the way.
var _margin: float = 0.25
## True for natives, whom standing units stop as well.
var _is_native: bool = false
## After hitting something it goes back the way it came, so that nothing lies between where
## it was and where it ends. For members of a squad, who walk straight back.
var _keeps_line: bool = false

var _spin: float = 0.0
## The turn it comes to rest at.
var _rest: float = 0.0
var _is_down: bool = false
var _time: float = 0.0
var _lies: float = 0.0


func _init(push: Vector3, margin: float, is_native: bool, keeps_line: bool = false) -> void:
	_margin = margin
	_is_native = is_native
	_keeps_line = keeps_line
	add(push)


## Another push while it flies.
func add(push: Vector3) -> void:
	# Several at once don't send it into the clouds.
	var up := maxf(velocity.y, push.y)
	velocity += push
	velocity.y = up
	velocity = velocity.limit_length(TOP_SPEED)
	var along := Vector3(push.x, 0.0, push.z)
	if along.length_squared() > 0.0001:
		way = along.normalized()
	if push.y >= TUMBLES_FROM:
		_spin = randf_range(5.0, 11.0)
	_is_down = false


func is_flying() -> bool:
	return not _is_down


## False once it stands again.
func is_going_on() -> bool:
	return not _is_down or _time < _lies + (GETS_UP if _rest > 0.0 else 0.0)


## False once one who died has disappeared.
func is_body_there() -> bool:
	return not _is_down or _time < DEAD_LIES + DEAD_SINKS


## Go on from a position for a moment. Returns the new position.
func move(from: Vector3, delta: float) -> Vector3:
	if _is_down and velocity == Vector3.ZERO:
		_time += delta
		if _time > _lies:
			tilt = _rest * maxf(1.0 - (_time - _lies) / GETS_UP, 0.0)
		return from
	if _is_down:
		tilt = move_toward(tilt, _rest, 10.0 * delta)
		velocity = velocity.move_toward(Vector3.ZERO, FRICTION * delta)
	else:
		velocity.y -= GRAVITY * delta
		height += velocity.y * delta
		tilt += _spin * delta
		if height <= 0.0:
			_hit_ground()
	return _slide(from, delta)


## The same for one who died: it stays down, and sinks.
func move_dead(from: Vector3, delta: float) -> Vector3:
	if not _is_down or velocity != Vector3.ZERO:
		return move(from, delta)
	_time += delta
	tilt = move_toward(tilt, _rest, 10.0 * delta)
	if _time > DEAD_LIES:
		height -= SINK_SPEED * delta
	return from


func _hit_ground() -> void:
	height = 0.0
	var fall := -velocity.y
	velocity *= SKID
	velocity.y = 0.0
	if fall >= LEAST_BOUNCE:
		velocity.y = fall * BOUNCE
		_spin *= SKID
		return
	_is_down = true
	_time = 0.0
	_lies = LIES * randf_range(0.5, 1.5)
	if _spin > 0.0:
		# On its back or its front, whichever is next.
		tilt = fposmod(tilt, TAU)
		_rest = PI * 0.5 if tilt < PI else PI * 1.5
	else:
		_lies = 0.0


## Each direction on its own, as in FlowField.step. There is only something to look at when
## its edge or its middle gets to another cell.
func _slide(from: Vector3, delta: float) -> Vector3:
	if velocity.x != 0.0:
		var x := from.x + velocity.x * delta
		var edge := signf(velocity.x) * _margin
		var ahead := floori(x + edge)
		if (ahead == floori(from.x + edge) and floori(x) == floori(from.x)) or (
			_is_open(ahead, floori(from.z - _margin)) and _is_open(ahead, floori(from.z + _margin))
		):
			from.x = x
		else:
			velocity.x *= -OFF_WALL
			if _keeps_line:
				velocity.z *= -OFF_WALL
				return from
	if velocity.z != 0.0:
		var z := from.z + velocity.z * delta
		var edge := signf(velocity.z) * _margin
		var ahead := floori(z + edge)
		if (ahead == floori(from.z + edge) and floori(z) == floori(from.z)) or (
			_is_open(floori(from.x - _margin), ahead) and _is_open(floori(from.x + _margin), ahead)
		):
			from.z = z
		else:
			velocity.z *= -OFF_WALL
			if _keeps_line:
				velocity.x *= -OFF_WALL
	return from


func _is_open(x: int, y: int) -> bool:
	var cell := Vector2i(x, y)
	return BuildGrid.is_free(cell) and not (_is_native and BuildGrid.stand_at(cell) != null)
