## Holding — lets natives of a wave attack units that close the way before they go around them.
## Each such unit holds a few at a time (BlockAbility.holds). All others follow the flow past it,
## and once somebody falls, the next one comes. HordeManager owns this and asks it.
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
## A path that ends further away than its reach and this doesn't lead to the unit.
const CLOSE: float = 1.0

## Unit -> how many natives it holds, or is about to.
var _held: Dictionary = {}
var _tries: int = 0


## Count again who holds how many. Call this in every frame before anything else.
func count(natives: Array[HordeUnit]) -> void:
	_tries = TRIES
	_held.clear()
	for unit: PlayerUnit in BuildGrid.stands():
		if unit.is_alive() and unit.camp == null and unit.block.holds > 0:
			_held[unit] = 0
	for native: HordeUnit in natives:
		if native.goes_for != null and not _held.has(native.goes_for):
			native.goes_for = null   # it fell or walked off
		var unit := native.goes_for if native.goes_for != null else native.unit_target
		if unit != null and native.state != HordeUnit.State.DEAD and _held.has(unit):
			_held[unit] += 1


func is_empty() -> bool:
	return _held.is_empty()


## True if a native may start to fight a unit. One that doesn't hold anybody can be fought by all.
func may_fight(native: HordeUnit, unit: PlayerUnit) -> bool:
	return (
		native.goes_for == unit or native.territory != null or not _held.has(unit)
		or _held[unit] < unit.block.holds)


## A native starts to fight a unit.
func add(native: HordeUnit, unit: PlayerUnit) -> void:
	if _held.has(unit) and native.goes_for != unit:
		_held[unit] += 1


## Send a native to the nearest unit that has room for one more and that it can get to, if any.
func send(native: HordeUnit) -> void:
	if native.stray_wait > 0.0 or _tries <= 0:
		return
	var nearest: PlayerUnit = null
	var nearest_distance := native.data.pursuit_range
	for unit: PlayerUnit in _held:
		if _held[unit] >= unit.block.holds:
			continue
		var distance := unit.distance_to(native.position)
		if distance <= nearest_distance:
			nearest = unit
			nearest_distance = distance
	if nearest == null:
		return
	_tries -= 1
	var path := NavManager.find_path(native.position, nearest.nearest_spot(native.position))
	if path.is_empty() or nearest.distance_to(path[-1]) > native.data.unit_reach + CLOSE or (
		_length_of(native.position, path) > native.data.pursuit_range * LONGEST_WAY
	):
		native.stray_wait = PATIENCE
		return
	if native.mover == null:
		native.mover = Mover.new(MoveAbility.of(native.data))
		native.mover.speed = native.speed
	native.mover.follow(path)
	native.goes_for = nearest
	_held[nearest] += 1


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
	if not native.mover.is_walking():
		native.goes_for = null   # something closed the way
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
