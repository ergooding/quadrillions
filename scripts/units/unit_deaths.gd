## UnitDeaths — shows how the player's units die. UnitManager owns it, tells it who fell and
## how, and has it draw the bodies together with the living. It is only a look: whoever is
## here is already gone from the game, and closes no way.
##
## How somebody dies depends on the last Blow and on their DeathLook. A strong one or an
## explosion tears them apart. Otherwise they fall over, or lose their pressure: they swell,
## spurt and burst. Fire has them flail about first. Giants stagger, and then come down.
## It works for any model, because it only turns it, scales it and cuts it into Pieces.
class_name UnitDeaths
extends Node3D

## Something heavy hit the ground there.
signal came_down(at: Vector3, radius: float)

## No more bodies than this at once. The oldest go first.
const MOST_BODIES: int = 120
## Seconds between two spurts of somebody who bursts soon, and of a body on the ground.
const SPURT_INTERVAL: float = 0.07
const LEAK_INTERVAL: float = 0.24
const LEAKS_FOR: float = 1.6
## How much one swells before it bursts.
const SWELLS: float = 0.5
## Members of a squad that die together don't do so at the very same moment.
const LATEST: float = 0.3
const FLAIL_SPEED: float = 2.6
## An explosion tears this share of those apart who survive the blow itself in one piece.
const TORN_BY_BLAST: float = 0.6

## How far wounds cover a body, and burns.
const HARM: float = 0.55
const BURNT: float = 1.0

enum Way { FALLS, SWELLS, FLAILS, STAGGERS }


class Dying:
	var data: UnitData = null
	var look: DeathLook = null
	var position: Vector3
	var facing: Vector3
	var pose: int = 0
	var blow: Blow = null
	var way: Way = Way.FALLS
	var time: float = 0.0
	var spurt_left: float = 0.0
	var parts_lost: int = 0
	## Turns it over. It is always there, but it only moves once it falls.
	var flight: Flight = null
	var falls: bool = false
	## Seconds since it hit the ground, or below 0.
	var down_for: float = -1.0
	var size: float = 1.0
	var is_burnt: bool = false
	var pattern: float = 0.0


var shots: Shots = null
var splats: Splats = null

var _pieces: Pieces = null
var _bodies: Array[Dying] = []


func _ready() -> void:
	name = "UnitDeaths"
	_pieces = Pieces.new()
	_pieces.name = "Pieces"
	_pieces.shots = shots
	_pieces.splats = splats
	add_child(_pieces)


## Get ready for a type, with the model it has now.
func prepare(data: UnitData, model: PoseModel) -> void:
	_pieces.prepare(data, model.shown_idle_mesh(), model.material(), DeathLook.of(data).pieces)


## One unit or member of a squad fell. flight is how it was being thrown, or null.
func add(
		data: UnitData, at: Vector3, facing: Vector3, pose: int, blow: Blow,
		flight: Flight = null) -> void:
	var dying := Dying.new()
	dying.data = data
	dying.look = DeathLook.of(data)
	dying.position = at
	dying.facing = facing
	dying.pose = pose
	dying.blow = blow
	dying.pattern = float(randi() % 7)
	dying.time = -randf() * LATEST if data.members > 1 else 0.0
	if blow.way == Vector3.ZERO:
		blow.way = Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	var is_torn := blow.force >= dying.look.torn_from or (
		blow.cause == Blow.Cause.BLAST and randf() < TORN_BY_BLAST)
	if dying.look.is_giant:
		dying.way = Way.STAGGERS
	elif is_torn and blow.cause != Blow.Cause.FIRE:
		_tear(dying, 1.0)
		return
	elif blow.cause == Blow.Cause.FIRE:
		dying.way = Way.FLAILS
	elif flight != null:
		dying.flight = flight
		dying.falls = true
	elif randf() < dying.look.bursts:
		dying.way = Way.SWELLS
	if dying.flight == null:
		dying.flight = Flight.new(Vector3.ZERO, UnitManager.FLIGHT_MARGIN, false)
		dying.flight.way = blow.way
	dying.flight.dead_lies = dying.look.lies
	_bodies.append(dying)
	_gush(dying, 5, 1.0)
	if _bodies.size() > MOST_BODIES:
		_bodies = _bodies.slice(-MOST_BODIES)


func count_bodies() -> int:
	return _bodies.size()


func update(delta: float) -> void:
	_pieces.update(delta)
	if not _bodies.is_empty():
		_bodies = _bodies.filter(func(dying: Dying) -> bool: return _go_on(dying, delta))


## Before make_room of the models, and after it.
func count_in(models: Dictionary) -> void:
	for dying: Dying in _bodies:
		var model: PoseModel = models[dying.data]
		if dying.way == Way.FLAILS and not dying.falls:
			dying.pose = model.pose_of("walk", dying.time * FLAIL_SPEED + dying.pattern * 0.15)
		elif dying.flight.is_flying() and dying.flight.height > 0.0:
			dying.pose = model.pose_of("walk", dying.time * HordeManager.KICKS + dying.pattern * 0.15)
		model.counts[dying.pose] += 1


func put_in(models: Dictionary) -> void:
	for dying: Dying in _bodies:
		(models[dying.data] as PoseModel).put_flying(
			dying.pose, Terrain.lift(dying.position), dying.flight, dying.facing, dying.size,
			BURNT if dying.is_burnt else HARM, dying.pattern)


# ---------------------------------------------------------------------------
# What happens to them
# ---------------------------------------------------------------------------

## Returns false once nothing is left of it.
func _go_on(dying: Dying, delta: float) -> bool:
	dying.time += delta
	if dying.time < 0.0:
		return true
	if dying.falls:
		return _fall(dying, delta)
	match dying.way:
		Way.FALLS:
			_start_to_fall(dying)
		Way.SWELLS:
			return _swell(dying, delta)
		Way.FLAILS:
			_flail(dying, delta)
		Way.STAGGERS:
			_stagger(dying, delta)
	return true


func _swell(dying: Dying, delta: float) -> bool:
	var part := dying.time / dying.look.throes
	if part >= 1.0:
		_tear(dying, 0.8)
		return false
	dying.size = 1.0 + SWELLS * part * part
	# It shakes faster and faster.
	dying.flight.tilt = sin(dying.time * (22.0 + 25.0 * part)) * (0.06 + 0.16 * part)
	dying.spurt_left -= delta
	if dying.spurt_left <= 0.0:
		dying.spurt_left = SPURT_INTERVAL * (1.4 - part)
		_gush(dying, 3, 0.8 + part)
	return true


func _flail(dying: Dying, delta: float) -> void:
	dying.is_burnt = true
	dying.facing = dying.facing.rotated(Vector3.UP, sin(dying.time * 9.0 + dying.pattern) * 9.0 * delta)
	dying.flight.tilt = sin(dying.time * 13.0) * 0.18
	dying.spurt_left -= delta
	if dying.spurt_left <= 0.0:
		dying.spurt_left = SPURT_INTERVAL
		shots.burn(_inside(dying), dying.data.height * 0.35)
	if dying.time >= dying.look.flails:
		_start_to_fall(dying)


func _stagger(dying: Dying, delta: float) -> void:
	var part := dying.time / dying.look.throes
	if dying.blow.cause == Blow.Cause.FIRE:
		dying.is_burnt = true
	# It leans the way it will fall, a bit further each time.
	dying.flight.tilt = 0.10 * part + sin(dying.time * 9.0) * 0.07 * (0.5 + part)
	dying.spurt_left -= delta
	if dying.spurt_left <= 0.0:
		dying.spurt_left = SPURT_INTERVAL
		_gush(dying, 3, 1.0 + part)
		if dying.is_burnt:
			shots.burn(_inside(dying), dying.data.height * 0.25)
	# Parts of it give way.
	if dying.parts_lost < 3 and part > 0.3 * (dying.parts_lost + 1):
		dying.parts_lost += 1
		_pieces.scatter(
			dying.data, _place_of(dying), Vector3.UP * 2.0, dying.look.burst_speed, dying.look.fluid,
			not dying.is_burnt, 1)
		shots.pop(_inside(dying), dying.data.height * 0.4, dying.look.fluid)
		_gush(dying, 8, 1.8)
	if part >= 1.0:
		_start_to_fall(dying)


func _start_to_fall(dying: Dying) -> void:
	var lean := dying.flight.tilt
	dying.flight = Flight.fall(
		dying.blow.way.rotated(Vector3.UP, 0.0 if dying.look.is_giant else randf_range(-0.3, 0.3)),
		dying.data.height, MoveAbility.of(dying.data).weight, UnitManager.FLIGHT_MARGIN, false)
	dying.flight.tilt = maxf(lean, 0.0)
	dying.flight.dead_lies = dying.look.lies
	dying.falls = true


func _fall(dying: Dying, delta: float) -> bool:
	dying.position = dying.flight.move_dead(dying.position, delta)
	if dying.flight.is_flying():
		return true
	if dying.down_for < 0.0:
		dying.down_for = 0.0
		if not _hit_ground(dying):
			return false
	dying.down_for += delta
	dying.spurt_left -= delta
	if dying.spurt_left <= 0.0 and dying.down_for < LEAKS_FOR:
		dying.spurt_left = LEAK_INTERVAL
		if dying.is_burnt:
			shots.burn(_inside(dying), dying.data.height * 0.2)
		else:
			_gush(dying, 3, 0.9 * (1.0 - dying.down_for / LEAKS_FOR))
	return dying.flight.is_body_there()


## Returns false if it breaks to pieces there.
func _hit_ground(dying: Dying) -> bool:
	if not dying.is_burnt:
		splats.add(
			dying.position, dying.blow.way, dying.data.height * dying.look.pool, dying.look.fluid)
	if not dying.look.is_giant:
		return true
	shots.dust(dying.position, dying.data.height * 0.8)
	came_down.emit(dying.position, dying.data.height)
	if dying.blow.force >= dying.look.torn_from or dying.blow.cause == Blow.Cause.BLAST:
		_tear(dying, 1.0)
		return false
	_pieces.scatter(
		dying.data, _place_of(dying), dying.blow.way * 2.0, dying.look.burst_speed * 0.7,
		dying.look.fluid, not dying.is_burnt, 3)
	_gush(dying, 14, 1.6)
	return true


func _tear(dying: Dying, force: float) -> void:
	var look := dying.look
	var push := dying.blow.way * look.burst_speed * 0.7 * clampf(dying.blow.force, 0.4, 1.5)
	_pieces.scatter(
		dying.data, _place_of(dying), push * force, look.burst_speed * force, look.fluid,
		not dying.is_burnt)
	shots.pop(Terrain.lift(dying.position) + Vector3.UP * dying.data.height * 0.4,
		dying.data.height * 0.9, look.fluid)
	_gush(dying, 16, 1.7)
	splats.add(dying.position, dying.blow.way, dying.data.height * look.pool * 1.2, look.fluid)


## Fluid shoots out of it. force is how fast, and 1 is for a wound.
func _gush(dying: Dying, drops: int, force: float) -> void:
	if not dying.is_burnt:
		shots.gush(
			_inside(dying), dying.blow.way * (0.5 if dying.down_for < 0.0 else 0.0), drops, force,
			dying.data.height, dying.look.fluid)


## A spot somewhere in its body, height included.
func _inside(dying: Dying) -> Vector3:
	var tall := dying.data.height * (cos(dying.flight.tilt) if dying.flight != null else 1.0)
	return Terrain.lift(dying.position) + Vector3(
		randf_range(-0.6, 0.6) * dying.data.radius, maxf(tall * randf_range(0.3, 0.9), 0.1),
		randf_range(-0.6, 0.6) * dying.data.radius)


## Where its model is now.
func _place_of(dying: Dying) -> Transform3D:
	var side := Vector3(dying.facing.z, 0.0, -dying.facing.x)
	var turn := Basis(side, Vector3.UP, dying.facing)
	if dying.flight != null and dying.flight.tilt != 0.0:
		turn = Basis(Vector3.UP.cross(dying.flight.way).normalized(), dying.flight.tilt) * turn
	return Transform3D(turn * (dying.data.size * dying.size), Terrain.lift(dying.position))
