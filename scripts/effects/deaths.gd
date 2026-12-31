## Deaths — shows how the player's units and the locals die, and how the largest locals fall apart
## while they still fight. UnitManager and HordeManager each own one, tell it who fell and how,
## and draw the bodies together with the living. It is only a look: whoever is here is already
## gone from the game, and closes no way.
##
## How somebody dies depends on the last Blow and on their DeathLook. An explosion tears them
## apart and throws the pieces far, black and smoking. A hit has them fall over, spin around, swell
## and burst, or stagger on without a head, and a very strong one breaks them where they stand.
## Fire has them flail about first. Giants stagger, and then come down or blow up.
## It works for any model, because it only turns it, scales it and cuts it into Pieces.
class_name Deaths
extends Node3D

## Something heavy hit the ground there.
signal came_down(at: Vector3, radius: float)
## An engine blew up there.
signal blew_up(at: Vector3, force: Push, color: Color)
## A part of a local fell off.
signal came_off(data: EntityData, at: Vector3)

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
## With more locals than this in their throes, the next ones just fall over.
const MOST_ACTS: int = 50
## The most locals that die like that in one tick. A volley can kill a hundred at once, and the
## rest of them only fall. Twice as many for explosions, which must never look like other weapons.
const MOST_AT_ONCE: int = 16
## How fast somebody without a head runs on, as a share of their speed, and how fast a hit spins
## somebody around, in radians per second.
const RUNS_ON: float = 0.55
const SPIN: float = 17.0
const SPINS_FOR: float = 0.6
## How a heavy blow sends somebody into the air, along the ground and upwards.
const LAUNCH := Vector2(4.5, 8.5)
## What is left of the health of a dead body that keeps its head. See Pieces.DEAD_ONLY.
const KEEPS_HEAD: float = 0.004
## From which share of the health lost an engine leaks, and burns, and how often in a second.
const LEAKS_FROM: float = 0.25
const BURNS_FROM: float = 0.65
const LEAKS_PER_SECOND: float = 9.0
const FIREBALL := Color(1.0, 0.5, 0.12)

## How far wounds cover a body, and burns.
const HARM: float = 0.55
const BURNT: float = 1.0

enum Way { FALLS, SWELLS, FLAILS, STAGGERS, HEADLESS, SPINS }


class Dying:
	var data: EntityData = null
	## The local it is, or null for a unit.
	var native: HordeUnit = null
	## How large it is compared to its type, and how tall that makes it.
	var scale: float = 1.0
	var height: float = 1.0
	## The share of its health it had lost before the last blow.
	var lost: float = 0.0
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


var shots: Shots = null:
	set(value):
		shots = value
		_pieces.shots = value
var splats: Splats = null:
	set(value):
		splats = value
		_pieces.splats = value

## Set by HordeManager: it takes back a local who is falling over, and says where the camera looks.
var take_back: Callable
var in_view: Rect2 = Rect2()

var _pieces := Pieces.new()
var _looks: Dictionary = {}   # EntityData -> DeathLook
var _new: int = 0   # locals who died the long way since the last tick
var _bodies: Array[Dying] = []
## The hurt locals of the kinds that fall apart -> the most of their health that was ever gone.
var _broken: Dictionary = {}


func _ready() -> void:
	name = "Deaths"
	_pieces.name = "Pieces"
	add_child(_pieces)


## Get ready for a type, with the model it has now.
func prepare(data: EntityData, model: PoseModel) -> void:
	if data is EnemyData:
		if data.model != null:
			_pieces.prepare_later(data, model.shown_idle_mesh(), model.material(), _look_of(data).pieces)
		return
	_pieces.prepare(data, model.shown_idle_mesh(), model.material(), _look_of(data).pieces)


## One unit or member of a squad fell. flight is how it was being thrown, or null.
func add(
		data: EntityData, at: Vector3, facing: Vector3, pose: int, blow: Blow,
		flight: Flight = null) -> void:
	var dying := _begin(data, at, facing, blow)
	dying.pose = pose
	dying.time = -randf() * LATEST if data.get("members") > 1 else 0.0
	var is_torn := blow.force >= dying.look.torn_from or (
		blow.cause == Blow.Cause.BLAST and randf() < dying.look.torn_by_blast)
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


func _look_of(data: EntityData) -> DeathLook:
	if not _looks.has(data):
		_looks[data] = DeathLook.of(data)
	return _looks[data]


func _begin(data: EntityData, at: Vector3, facing: Vector3, blow: Blow) -> Dying:
	var dying := Dying.new()
	dying.data = data
	dying.look = _look_of(data)
	dying.height = data.height
	dying.position = at
	dying.facing = facing
	dying.blow = blow
	dying.pattern = float(randi() % 7)
	if blow.way == Vector3.ZERO:
		blow.way = Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	return dying


## A local died where the player sees it. lost is the share of its health it had lost before.
## Returns false if it only falls over, or flies on, which HordeManager does for it.
func add_native(u: HordeUnit, blow: Blow, lost: float) -> bool:
	u.hp = u.most_hp * KEEPS_HEAD
	_broken.erase(u)
	var data := u.data
	if not _pieces.is_ready_for(data) or not _is_in_view(u):
		return false
	_new += 1
	var room := MOST_AT_ONCE * (2 if blow.cause == Blow.Cause.BLAST else 1)
	if _new > room and not _look_of(data).is_giant:
		return false
	var dying := _begin(data, u.drawn_position(), u.facing, blow)
	var look := dying.look
	dying.native = u
	dying.scale = u.size
	dying.height *= u.size
	dying.lost = lost
	if look.is_giant:
		return _act(dying, Way.STAGGERS)
	if blow.cause == Blow.Cause.FIRE:
		return _act(dying, Way.FLAILS)
	if blow.cause == Blow.Cause.BLAST:
		if randf() < look.torn_by_blast:
			_tear(dying, 1.0)
			u.flight = null
			return true
		_gush(dying, 3, 1.0)
		return false
	if u.flight != null:
		_gush(dying, 4, 1.2)
		return false
	if blow.cuts and randf() < look.halved:
		var how := _throw_of(dying, 0.6)
		how.push += Vector3.UP * 3.0
		_pieces.halve(data, _place_of(dying), how)
		_gush(dying, 9, 1.4)
		_spill(dying, 1.0)
		return true
	if blow.is_blunt and randf() < look.launched:
		u.flight = Flight.new(
			blow.way * LAUNCH.x + Vector3.UP * LAUNCH.y * randf_range(0.7, 1.1), FlowField.MARGIN, true)
		_gush(dying, 5, 1.2)
		return false
	if blow.force >= look.torn_from:
		_tear(dying, 0.7)
		return true
	var roll := randf()
	if roll < look.headless and _act(dying, Way.HEADLESS):
		u.hp = 0.0
		var how := _throw_of(dying, 0.35)
		how.push = how.push * 0.4 + Vector3.UP * randf_range(5.0, 8.0)
		_pieces.shed(data, _place_of(dying), how, Pieces.DEAD_ONLY, 1.0)
		_gush(dying, 8, 1.3)
		return true
	if roll < look.headless + look.spins and _act(dying, Way.SPINS):
		_gush(dying, 5, 1.1)
		return true
	_gush(dying, 4, 1.0)
	return false


## Returns false if too many are at it already.
func _act(dying: Dying, way: Way) -> bool:
	if _bodies.size() >= MOST_ACTS and not dying.look.is_giant:
		return false
	var u := dying.native
	dying.way = way
	dying.flight = Flight.new(Vector3.ZERO, FlowField.MARGIN, true)
	dying.flight.way = dying.blow.way
	dying.flight.dead_lies = dying.look.lies
	u.position = dying.position   # it dies where it is seen
	u.lateral_offset = Vector3.ZERO
	u.velocity = Vector3.ZERO
	u.floor_height = Terrain.height_at(dying.position)
	u.flight = dying.flight
	u.is_dying = true
	_bodies.append(dying)
	if way == Way.STAGGERS:
		u.hp = 0.0
		_come_off(dying, dying.lost, 1.0, 1.0)
	return true


## A local lives on with less of its health. What that much damage tears off falls off, and never
## twice, even if somebody mended it in between.
func hurt(u: HordeUnit) -> void:
	if not _pieces.falls_apart(u.data):
		return
	var lost := clampf(1.0 - u.hp / u.most_hp, 0.0, 1.0)
	var before: float = _broken.get(u, 0.0)
	if lost <= before:
		return
	_broken[u] = lost
	if not _is_in_view(u):
		return
	var dying := _begin(u.data, u.drawn_position(), u.facing, Blow.new())
	dying.native = u
	dying.scale = u.size
	dying.height *= u.size
	_come_off(dying, before, lost, 0.6)


func _come_off(dying: Dying, from: float, to: float, force: float) -> void:
	var how := _throw_of(dying, force)
	how.push = how.push * 0.4 + Vector3.UP * 2.0
	how.lasts = 2.0
	var count := _pieces.shed(dying.data, _place_of(dying), how, from, to)
	if count == 0:
		return
	var spot := _inside(dying)
	shots.pop(spot, dying.height * 0.3, dying.look.steam if dying.look.is_machine else dying.look.fluid_of(dying.data))
	shots.sparks(spot, 7, sqrt(dying.height))
	_gush(dying, 5, 1.3)
	came_off.emit(dying.data, dying.position)


func _is_in_view(u: HordeUnit) -> bool:
	return u.is_seen and in_view.has_point(Vector2(u.position.x, u.position.z))


## The locals who are in their throes, for the picture.
func natives() -> Array[HordeUnit]:
	var result: Array[HordeUnit] = []
	for dying: Dying in _bodies:
		if dying.native != null:
			result.append(dying.native)
	return result


func count_bodies() -> int:
	return _bodies.size()


func clear() -> void:
	_bodies.clear()
	_broken.clear()
	_pieces.clear()


func update(delta: float) -> void:
	_new = 0
	_pieces.update(delta)
	if not _bodies.is_empty():
		_bodies = _bodies.filter(func(dying: Dying) -> bool: return _go_on(dying, delta))
	for u: HordeUnit in _broken.keys():
		if u.state == HordeUnit.State.DEAD:
			_broken.erase(u)
		elif randf() < delta * LEAKS_PER_SECOND * (_broken[u] - LEAKS_FROM) and _is_in_view(u):
			_leak(u, _broken[u])


## A damaged one that fights on steams or smokes, throws sparks, and burns in the end.
func _leak(u: HordeUnit, lost: float) -> void:
	var look := _look_of(u.data)
	var tall := u.data.height * u.size
	var spot := Vector3(u.position.x, u.floor_height, u.position.z) + u.lateral_offset + Vector3(
		randf_range(-0.6, 0.6) * u.data.radius, tall * randf_range(0.35, 0.8),
		randf_range(-0.6, 0.6) * u.data.radius)
	if not look.is_machine:
		shots.gush(spot, Vector3.ZERO, 2, 0.7, tall, look.fluid_of(u.data))
	elif lost > BURNS_FROM and randf() < 0.5:
		shots.burn(spot, sqrt(tall) * 0.24)
	elif randf() < 0.25:
		shots.sparks(spot, 4, sqrt(tall))
	else:
		shots.leak(spot, (spot - u.drawn_position()).normalized(), sqrt(tall) * 0.45, look.steam)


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
			if dying.look.cooks_off != null and dying.time >= dying.look.throes:
				_cook_off(dying)
				return false
		Way.HEADLESS:
			_run_on(dying, delta)
		Way.SPINS:
			_spin(dying, delta)
	if dying.native == null:
		return true
	dying.native.facing = dying.facing
	if dying.falls and not dying.look.is_giant:
		# The rest is only falling, which HordeManager does for all of them at once.
		dying.native.flight = dying.flight
		take_back.call(dying.native)
		return false
	return true


## Without a head it runs on for a moment, in no particular direction.
func _run_on(dying: Dying, delta: float) -> void:
	var part := dying.time / dying.look.throes
	dying.facing = dying.facing.rotated(
		Vector3.UP, sin(dying.time * 6.0 + dying.pattern) * 5.0 * delta)
	var to := dying.position + dying.facing * MoveAbility.of(dying.data).speed * RUNS_ON * (1.0 - part) * delta
	if BuildGrid.is_free(BuildGrid.world_to_cell(to)):
		dying.position = to
		dying.native.position = to
		dying.native.floor_height = Terrain.height_at(to)
	dying.flight.tilt = sin(dying.time * 11.0) * 0.16 + 0.1 * part
	dying.spurt_left -= delta
	if dying.spurt_left <= 0.0:
		dying.spurt_left = SPURT_INTERVAL
		var neck := _place_of(dying) * Vector3(0.0, dying.data.height / dying.data.size * 0.85, 0.0)
		shots.gush(neck, Vector3.ZERO, 2, 1.1 - 0.7 * part, dying.height, dying.look.fluid_of(dying.data))
	if part >= 1.0:
		dying.blow.way = dying.facing
		_start_to_fall(dying)


func _spin(dying: Dying, delta: float) -> void:
	var part := minf(dying.time / SPINS_FOR, 1.0)
	dying.facing = dying.facing.rotated(
		Vector3.UP, SPIN * (1.0 - 0.6 * part) * (1.0 if int(dying.pattern) % 2 == 0 else -1.0) * delta)
	dying.flight.tilt = 0.45 * part * part
	dying.spurt_left -= delta
	if dying.spurt_left <= 0.0:
		dying.spurt_left = SPURT_INTERVAL
		shots.gush(_inside(dying), dying.facing, 2, 0.9, dying.height, dying.look.fluid_of(dying.data))
	if part >= 1.0:
		_start_to_fall(dying)


## The boiler goes, or whatever it has, and nothing stays in one piece.
func _cook_off(dying: Dying) -> void:
	var push := dying.look.cooks_off
	blew_up.emit(dying.position, push, FIREBALL)
	var how := _throw_of(dying, 1.0)
	how.push = Vector3.UP * push.lift
	how.burst = push.speed
	how.is_charred = true
	how.spills = false
	how.lasts = 2.5
	_pieces.scatter(dying.data, _place_of(dying), how, 1.0)
	shots.sparks(_inside(dying), 26, dying.height * 0.8)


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
		shots.burn(_inside(dying), dying.height * 0.35)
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
		if dying.is_burnt or dying.look.is_machine:
			shots.burn(_inside(dying), dying.height * (0.12 + 0.16 * part))
		if dying.look.is_machine:
			shots.sparks(_inside(dying), 3, sqrt(dying.height))
	# Parts of it give way. Those of a local have all come off by now.
	if dying.native == null and dying.parts_lost < 3 and part > 0.3 * (dying.parts_lost + 1):
		dying.parts_lost += 1
		var how := _throw_of(dying, 1.0)
		how.push = Vector3.UP * 2.0
		_pieces.scatter(dying.data, _place_of(dying), how, dying.lost, 1)
		shots.pop(_inside(dying), dying.height * 0.4, dying.look.fluid_of(dying.data))
		_gush(dying, 8, 1.8)
	elif dying.native != null and dying.parts_lost < int(part * 5.0):
		dying.parts_lost += 1
		var spot := _inside(dying)
		shots.pop(spot, dying.height * 0.45, FIREBALL if dying.look.is_machine else dying.look.fluid_of(dying.data))
		_gush(dying, 8, 1.8)
	if part >= 1.0 and dying.look.cooks_off == null:
		_start_to_fall(dying)


func _start_to_fall(dying: Dying) -> void:
	var lean := dying.flight.tilt
	dying.flight = Flight.fall(
		dying.blow.way.rotated(Vector3.UP, 0.0 if dying.look.is_giant else randf_range(-0.3, 0.3)),
		dying.height, MoveAbility.of(dying.data).weight,
		UnitManager.FLIGHT_MARGIN if dying.native == null else FlowField.MARGIN, dying.native != null)
	dying.flight.tilt = maxf(lean, 0.0)
	dying.flight.dead_lies = dying.look.lies
	dying.falls = true


func _fall(dying: Dying, delta: float) -> bool:
	dying.position = dying.flight.move_dead(dying.position, delta)
	if dying.native != null:
		dying.native.position = dying.position
		dying.native.flight = dying.flight
		dying.native.floor_height = Terrain.height_at(dying.position)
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
			shots.burn(_inside(dying), dying.height * 0.2)
		else:
			_gush(dying, 3, 0.9 * (1.0 - dying.down_for / LEAKS_FOR))
	return dying.flight.is_body_there()


## Returns false if it breaks to pieces there.
func _hit_ground(dying: Dying) -> bool:
	if not dying.is_burnt:
		_spill(dying, 1.0)
	if not dying.look.is_giant:
		return true
	shots.dust(dying.position, dying.height * 0.8)
	came_down.emit(dying.position, dying.height)
	if dying.look.is_machine:
		shots.sparks(_inside(dying), 14, dying.height * 0.7)
	if dying.blow.force >= dying.look.torn_from or dying.blow.cause == Blow.Cause.BLAST:
		_tear(dying, 1.0)
		return false
	var how := _throw_of(dying, 0.7)
	how.push = dying.blow.way * 2.0
	_pieces.scatter(dying.data, _place_of(dying), how, 1.0 if dying.native != null else 0.0, 3)
	_gush(dying, 14, 1.6)
	return true


func _tear(dying: Dying, force: float) -> void:
	var is_blast := dying.blow.cause == Blow.Cause.BLAST
	var how := _throw_of(dying, force)
	if is_blast:
		how.push *= dying.look.blast_force
		how.burst *= dying.look.blast_force
		how.push += Vector3.UP * 2.5 * dying.look.blast_force
	var spot := Terrain.lift(dying.position) + Vector3.UP * dying.height * 0.4
	_pieces.scatter(dying.data, _place_of(dying), how, 1.0 if dying.look.is_giant and dying.native != null else 0.0)
	shots.pop(spot, dying.height * 0.9, dying.look.fluid_of(dying.data))
	if dying.look.is_machine:
		shots.sparks(spot, 14, dying.height * 0.7)
	_gush(dying, 16 if dying.native == null else 7, 1.7)
	_spill(dying, 1.2)


## How pieces of it fly after its last blow.
func _throw_of(dying: Dying, force: float) -> Pieces.Throw:
	var result := Pieces.Throw.new()
	result.push = dying.blow.way * dying.look.burst_speed * 0.7 * clampf(dying.blow.force, 0.4, 1.5) * force
	result.burst = dying.look.burst_speed * force
	result.fluid = dying.look.fluid_of(dying.data)
	result.is_charred = dying.native != null and dying.blow.cause == Blow.Cause.BLAST
	result.spills = not dying.is_burnt and not dying.look.is_machine and not result.is_charred
	return result


## The puddle that it leaves.
func _spill(dying: Dying, wide: float) -> void:
	splats.add(
		dying.position, dying.blow.way, dying.height * dying.look.pool * wide,
		dying.look.fluid_of(dying.data))


## Fluid shoots out of it. force is how fast, and 1 is for a wound.
func _gush(dying: Dying, drops: int, force: float) -> void:
	if not dying.is_burnt:
		shots.gush(
			_inside(dying), dying.blow.way * (0.5 if dying.down_for < 0.0 else 0.0), drops, force,
			dying.height, dying.look.fluid_of(dying.data))


## A spot somewhere in its body, height included.
func _inside(dying: Dying) -> Vector3:
	var tall := dying.height * (cos(dying.flight.tilt) if dying.flight != null else 1.0)
	return Terrain.lift(dying.position) + Vector3(
		randf_range(-0.6, 0.6) * dying.data.radius, maxf(tall * randf_range(0.3, 0.9), 0.1),
		randf_range(-0.6, 0.6) * dying.data.radius)


## Where its model is now.
func _place_of(dying: Dying) -> Transform3D:
	var side := Vector3(dying.facing.z, 0.0, -dying.facing.x)
	var turn := Basis(side, Vector3.UP, dying.facing)
	if dying.flight != null and dying.flight.tilt != 0.0:
		turn = Basis(Vector3.UP.cross(dying.flight.way).normalized(), dying.flight.tilt) * turn
	return Transform3D(turn * (dying.data.size * dying.size * dying.scale), Terrain.lift(dying.position))
