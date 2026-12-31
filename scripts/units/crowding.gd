## Crowding — keeps the player's light units from standing in a heap. On the way they pass each
## other freely, but where they stand, a few of them (ArmorAbility.shares) fill a spot like one
## unit in medium armor does. Whoever comes after that looks for the nearest spot with room, from
## where it can still hit its enemy if there is one, or else waits right behind. On the way
## somewhere it slips past enemies that larger units hold instead.
## UnitManager has one. It says who goes where, and UnitManager moves them.
class_name Crowding
extends RefCounted

## Physics frames between two looks at who stands where.
const LOOKS_EVERY: int = 10
## Room of a full spot, from one middle to the next: the cell that a unit in medium armor closes.
const SPOT: float = 1.0
## Whoever is closer than this to the middle of a spot stands in it. A little less than SPOT, so
## that nobody goes back and forth between two.
const INSIDE: float = 0.75
## How far it looks for room, how far apart the rings are on which it looks, and how many of them
## get to look at a time.
const LOOKS_FOR: float = 4.0
const RING: float = 0.5
const SEARCHES: int = 8
## Side of the squares by which it finds the spots around a place. What matters there must be
## in the next square at most.
const SQUARE: float = 1.5
## Seconds in which it would rather fight somebody else, after there was no room at an enemy.
const AVOIDS_FOR: float = 2.0
const NOBODY: Array = []
## It counts as standing there once it is this close to where it can strike.
const ARRIVES: float = 1.5
## It no longer waits for room at an enemy that is further away than this.
const LETS_GO: float = 6.0


## Some who stand together, or one that is in the way of all light ones.
class Spot:
	var middle: Vector3
	var who: int = 1
	var is_full: bool = false
	## How far around it nobody else stands, besides SPOT.
	var more: float = 0.0


var _spots: Dictionary = {}   # square -> Array[Spot]
## Enemies that larger units fight.
var _held: Dictionary = {}   # HordeUnit -> true
var _wait: int = 0
## Who of those without room looks first the next time.
var _next: int = 0


## Look at everybody, if it is time to.
func update(units: Array[PlayerUnit]) -> void:
	_wait -= 1
	if _wait > 0:
		return
	_wait = LOOKS_EVERY
	_spots.clear()
	var standing: Array[PlayerUnit] = []
	_held.clear()
	for unit: PlayerUnit in units:
		if unit.is_alive() and unit.target != null and unit.is_larger():
			_held[unit.target] = true
		if not unit.is_alive() or unit.squad != null or unit.flight != null or unit.ride != null:
			continue
		if _gives_way(unit):
			if _stands(unit):
				unit.stood_for += 1
				standing.append(unit)
			else:
				unit.stood_for = 0
				unit.room_at = Vector3.INF
				unit.waits_for = null
			continue
		unit.room_at = Vector3.INF
		unit.waits_for = null
		if not unit.mover.is_walking() and unit.is_larger():
			_add(unit.position, true, (unit.width() - 1) * 0.5)
	# Whoever was there first stays.
	standing.sort_custom(func(a: PlayerUnit, b: PlayerUnit) -> bool:
		return a.place < b.place if a.stood_for == b.stood_for else a.stood_for > b.stood_for)
	var left: Array[PlayerUnit] = []
	for unit: PlayerUnit in standing:
		if unit.waits_for != null and not _may_go_in(unit):
			unit.waits_for = null
			unit.room_at = Vector3.INF
		if not _join(_place_of(unit), unit) or unit.waits_for != null:
			left.append(unit)
	for i: int in range(mini(left.size(), SEARCHES)):
		_find_room(left[(_next + i) % left.size()])
	_next = 0 if left.is_empty() else (_next + SEARCHES) % left.size()


## Where it stands, or will in a moment.
static func _place_of(unit: PlayerUnit) -> Vector3:
	return unit.position if unit.room_at == Vector3.INF else unit.room_at


## Everybody does, unless something else says where they are, such as the cells that they close.
static func _gives_way(unit: PlayerUnit) -> bool:
	var armor := ArmorAbility.of(unit.data)
	return (
		armor != null and armor.shares > 0 and not BuildGrid.has_stand(unit) and unit.camp == null
		and unit.width() <= 1 and unit.mover.can_move() and not unit.has_task
		and not unit.is_climbing()
	)


## True if it is not on its way: it fights, waits or is at its post.
static func _stands(unit: PlayerUnit) -> bool:
	if unit.waits_for != null or unit.room_at != Vector3.INF:
		return true
	if unit.target != null and unit.weapon != null and unit.weapon.ability.can_reach(
		unit.position, Terrain.ground_height(unit.position), unit.target.spot_towards(unit.position)
	):
		# On a Move it goes past them.
		return not (unit.is_under_way and unit.order == PlayerUnit.Order.MOVE)
	# Those who are about to strike look for room before they get there.
	if unit.target != null and unit.weapon != null and not unit.weapon.ability.is_ranged() and (
		unit.position.distance_to(unit.target.spot_towards(unit.position)) < unit.weapon.ability.reach + ARRIVES
	):
		return true
	return not unit.mover.is_walking() and not unit.needs_path


## True while the enemy it waits for is still the one it wants, and close.
static func _may_go_in(unit: PlayerUnit) -> bool:
	return (
		unit.target == unit.waits_for and unit.target.state != HordeUnit.State.DEAD
		and unit.position.distance_to(unit.target.spot_towards(unit.position)) < LETS_GO
	)


## Take a place in the spot where it stands. Returns false if that is full.
func _join(at: Vector3, unit: PlayerUnit) -> bool:
	var joined: Spot = null
	var closest := INF
	var square := _square_of(at)
	for x: int in range(square.x - 1, square.x + 2):
		for y: int in range(square.y - 1, square.y + 2):
			for spot: Spot in _spots.get(Vector2i(x, y), NOBODY):
				var distance := _flat(spot.middle, at)
				if distance >= INSIDE + spot.more:
					continue
				if spot.is_full:
					return false
				if distance < closest:
					closest = distance
					joined = spot
	var shares := ArmorAbility.of(unit.data).shares
	if joined != null and joined.who >= shares:
		return false   # it needs a spot of its own
	if joined == null:
		_add(at, shares <= 1)
		return true
	joined.middle = (joined.middle * joined.who + at) / (joined.who + 1)
	joined.who += 1
	joined.is_full = joined.who >= shares
	return true


## The middles of the full spots so close to a place, and in z how far around them nobody stands.
func _full_near(at: Vector3, within: float) -> PackedVector3Array:
	var result := PackedVector3Array()
	var seen: Dictionary = {}
	var from := _square_of(at - Vector3(within, 0.0, within))
	var to := _square_of(at + Vector3(within, 0.0, within))
	for x: int in range(from.x, to.x + 1):
		for y: int in range(from.y, to.y + 1):
			for spot: Spot in _spots.get(Vector2i(x, y), NOBODY):
				if spot.is_full and not seen.has(spot):
					seen[spot] = true
					result.append(Vector3(spot.middle.x, spot.middle.z, SPOT + spot.more))
	return result


## True if one more could stand at a place, alone or with those who are there.
static func _has_room(at: Vector3, full: PackedVector3Array) -> bool:
	for spot: Vector3 in full:
		var x := spot.x - at.x
		var z := spot.y - at.z
		if x * x + z * z < spot.z * spot.z:
			return false
	return true


## Send it to the nearest place with room. One that waits already has one, but not at its enemy.
func _find_room(unit: PlayerUnit) -> void:
	var enemy := unit.target
	var behind := Vector3.INF
	var waits := unit.waits_for != null
	var full := _full_near(unit.position, LOOKS_FOR + SPOT)
	var turn := unit.place * 2.4   # not everybody to the same side
	# Whoever waits only needs to look at places from where it can hit its enemy.
	var hits_from := INF
	var foe := Vector3.ZERO
	if waits:
		hits_from = unit.weapon.ability.longest_reach(Terrain.ground_height(unit.position)) + RING
		foe = enemy.spot_towards(unit.position)
	for ring: int in range(1, int(LOOKS_FOR / RING) + 1):
		var around := ring * 6
		for i: int in range(around):
			var at := unit.position + Vector3(ring * RING, 0.0, 0.0).rotated(
				Vector3.UP, turn + TAU * i / around)
			if waits and _flat(at, foe) > hits_from or not _has_room(at, full):
				continue
			var reaches := enemy == null or unit.weapon.ability.can_reach(
				at, Terrain.ground_height(at), enemy.spot_towards(at))
			if not reaches and (waits or behind != Vector3.INF):
				continue
			if not BuildGrid.is_free(BuildGrid.world_to_cell(at)) or not NavManager.is_open_line(
				unit.position, at, unit.travel
			):
				continue
			if reaches:
				_send(unit, at)
				unit.waits_for = null
				return
			behind = at
	if enemy == null:
		return   # there is no room anywhere near, so it stays
	if unit.advances() and unit.prey == null and _is_held(enemy):
		_slip_past(unit, enemy)
		return
	unit.waits_for = enemy
	unit.avoids = enemy
	unit.avoids_left = AVOIDS_FOR
	if behind != Vector3.INF:
		_send(unit, behind)


## True if a larger unit fights this enemy, or the other way around.
func _is_held(enemy: HordeUnit) -> bool:
	return _held.has(enemy) or enemy.unit_target != null and enemy.unit_target.is_larger()


## Larger ones keep this enemy busy, so it goes on to where it was sent.
static func _slip_past(unit: PlayerUnit, enemy: HordeUnit) -> void:
	unit.slips_past = enemy
	unit.has_slipped = true
	unit.waits_for = null
	unit.room_at = Vector3.INF
	unit.target = null
	unit.strikes_back = false
	unit.needs_path = true


func _send(unit: PlayerUnit, at: Vector3) -> void:
	_join(at, unit)
	if unit.target != null:
		unit.room_at = at
	else:
		unit.post = at
		unit.needs_path = true


func _add(at: Vector3, is_full: bool, more: float = 0.0) -> void:
	var spot := Spot.new()
	spot.middle = at
	spot.is_full = is_full
	spot.more = more
	var from := _square_of(at - Vector3(more, 0.0, more))
	var to := _square_of(at + Vector3(more, 0.0, more))
	for x: int in range(from.x, to.x + 1):
		for y: int in range(from.y, to.y + 1):
			var square := Vector2i(x, y)
			if not _spots.has(square):
				_spots[square] = []
			_spots[square].append(spot)


static func _square_of(at: Vector3) -> Vector2i:
	return Vector2i(floori(at.x / SQUARE), floori(at.z / SQUARE))


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
