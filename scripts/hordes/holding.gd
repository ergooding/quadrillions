## Holding — lets natives of a wave leave their way for the player's units. A few at a time go
## after each unit they can get to: as many as it holds if it closes the way (BlockAbility.holds),
## or else as many as it draws (UnitData.draws). All others follow the flow past it, and once
## somebody falls, the next one comes. HordeManager owns this and asks it.
##
## This is the one time that natives of a wave leave the flow by themselves. The route preview
## shows where everybody else goes. An army that is dug in needs none of it: it is a target of
## the flow. Neither does a unit in the only way in, which the flow leads through.
class_name Holding
extends RefCounted

## They come from no further than this many times their pursuit_range, as they have to walk.
const LONGEST_WAY: float = 1.5
## Paths that are looked for in one frame, and seconds until one who found none tries again.
const TRIES: int = 4
const PATIENCE: float = 1.5
## Natives that look around in one frame, and seconds until one who saw nobody does so again.
const LOOKS: int = 40
const BLINK: float = 0.5
## A path that ends further away than its reach and this doesn't lead to the unit.
const CLOSE: float = 1.0

## Unit -> how many natives it holds, or is about to.
var _held: Dictionary = {}
var _tries: int = 0
var _looks: int = 0
## Units that can still draw somebody.
var _open: Array[PlayerUnit] = []
## Unit -> when somebody tries again to get to it, in seconds of the run, because it is shut in.
var _shut_in: Dictionary = {}
var _time: float = 0.0


## Count again who holds how many. Call this in every frame before anything else.
func count(swarm: Swarm, units: Array[PlayerUnit], delta: float) -> void:
	_tries = TRIES
	_looks = LOOKS
	_time += delta
	_held.clear()
	for unit: PlayerUnit in units:
		if unit.is_alive() and unit.camp == null and (unit.ride == null or not unit.ride.is_aboard):
			_held[unit] = 0
	var natives: Array[HordeUnit] = []
	swarm.after_units(natives)
	for native: HordeUnit in natives:
		if native.goes_for != null and not _held.has(native.goes_for):
			native.goes_for = null   # it fell, dug in or rides an elevator
		var unit := native.goes_for if native.goes_for != null else native.unit_target
		if unit != null and native.state != HordeUnit.State.DEAD and _held.has(unit):
			_held[unit] += 1
	_open.clear()
	for unit: PlayerUnit in _held:
		if _held[unit] < unit.draws() and _shut_in.get(unit, 0.0) <= _time:
			_shut_in.erase(unit)
			_open.append(unit)
	for unit: PlayerUnit in _shut_in.keys():
		if not _held.has(unit):
			_shut_in.erase(unit)


func is_empty() -> bool:
	return _open.is_empty()


## True if a native may start to fight a unit. One that doesn't close the way can be fought by
## all who touch it.
func may_fight(native: HordeUnit, unit: PlayerUnit) -> bool:
	return (
		native.goes_for == unit or native.territory != null or not _held.has(unit)
		or not BuildGrid.has_stand(unit) or _held[unit] < unit.draws())


## A native starts to fight a unit.
func add(native: HordeUnit, unit: PlayerUnit) -> void:
	if _held.has(unit) and native.goes_for != unit:
		_held[unit] += 1


## Send a native to the nearest unit that has room for one more and that it can get to, if any.
func send(native: HordeUnit) -> void:
	if native.stray_wait > 0.0 or _tries <= 0 or _looks <= 0:
		return
	_looks -= 1
	native.stray_wait = BLINK
	var nearest: PlayerUnit = null
	var nearest_distance := INF
	for unit: PlayerUnit in _open:
		if _held[unit] >= unit.draws() or _shut_in.has(unit):
			continue
		var distance := unit.distance_to(native.position)
		var seems := native.data.seems(distance, unit.data)
		if distance <= native.data.pursuit_range * unit.noticed() and seems < nearest_distance:
			nearest = unit
			nearest_distance = seems
	if nearest == null:
		return
	if native.mover == null:
		native.mover = Mover.new(MoveAbility.of(native.data))
		native.mover.speed = native.speed
	if _find_way(native, nearest):
		native.goes_for = nearest
		_held[nearest] += 1


## Lead a native to a unit. Returns false if it can't get there or it is too far.
func _find_way(native: HordeUnit, unit: PlayerUnit) -> bool:
	_tries -= 1
	native.stray_wait = PATIENCE
	var path := NavManager.find_path_on_foot(native.position, unit.nearest_spot(native.position))
	if path.is_empty() or unit.distance_to(path[-1]) > native.data.unit_reach + CLOSE:
		_shut_in[unit] = _time + PATIENCE
		return false
	if _length_of(native.position, path) > (
		native.data.pursuit_range * unit.noticed() * LONGEST_WAY
	):
		return false
	native.mover.follow(path)
	return true


## Move one that goes for a unit. Returns true once it can fight it by hand. One that shoots stops
## as soon as it can hit.
func walk(native: HordeUnit, delta: float) -> bool:
	var unit := native.goes_for
	native.velocity = Vector3.ZERO
	if unit.distance_to(native.drawn_position()) <= native.data.unit_reach:
		return true
	var spot := unit.nearest_spot(native.position)
	var attack := native.weapon.ability
	if attack.is_ranged() and attack.can_reach(
		native.position, Terrain.ground_height(native.position), spot
	):
		native.facing = native.position.direction_to(spot)
		return false
	var has_moved := unit.distance_to(native.mover.goal()) > native.data.unit_reach + CLOSE
	if not native.mover.is_walking() or (has_moved and native.stray_wait <= 0.0 and _tries > 0):
		if not has_moved or not _find_way(native, unit):
			native.goes_for = null   # something closed the way, or it got away
			native.stray_wait = PATIENCE
			return false
	var to := native.mover.walk(native.position, delta)
	native.velocity = (to - native.position) / delta
	native.walked += to.distance_to(native.position)
	native.position = to
	native.facing = native.mover.facing
	native.floor_height = Terrain.height_at(to + native.lateral_offset)
	return false


static func _length_of(from: Vector3, path: PackedVector3Array) -> float:
	var result := 0.0
	for point: Vector3 in path:
		result += from.distance_to(point)
		from = point
	return result
