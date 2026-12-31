## Formation — how a group that is sent somewhere together arranges itself: who has a shield and who
## fights hand to hand in front, who shoots behind them, and who doesn't fight last. UnitOrders makes one for
## each order. On the way, a March keeps the same order.
class_name Formation
extends RefCounted

## From the front to the back: whoever has a shield, in a shield wall or loose, then who fights hand
## to hand, then who shoots, those that blast and don't reach far before the rest.
enum Row {
	SHIELD_WALL, SHIELDS, MELEE_LINE, MELEE, BLAST_LINE, SHOOTER_LINE, SHOOTERS, HELPERS,
}

## In these, everybody closes the way.
const LINES: Array[Row] = [Row.SHIELD_WALL, Row.MELEE_LINE, Row.BLAST_LINE, Row.SHOOTER_LINE]

## Room between two rows, and between two in a row that don't close the way, in cells.
const GAP: float = 0.5
const SPACING: float = 1.0
## No more than this many of those stand side by side.
const WIDEST: int = 10


## Keeps those who were sent somewhere together in their places on the way: nobody gets further
## ahead than their row allows. Whoever has fallen behind catches up as fast as it can, and the
## others go no faster than the slowest of them. After a turn, those who belong in front pass the
## others as fast as they can, see Passing. A walking building can be among them.
class March:
	## Whoever is further ahead than it should be goes this much slower at most, and slows
	## down fully once it is so many cells too far. A little is allowed.
	const SLOWEST: float = 0.25
	const EASES: float = 3.0
	const SLACK: float = 0.5
	## Whoever is this far behind the first hurries.
	const HURRIES: float = 1.5
	## Those who belong in front hurry until they are so close to their place ahead of the others.
	const IN_PLACE: float = 0.25
	## So much further back is each row.
	const APART: float = 1.0
	## If there is a hole this long between some and the rest, neither waits for the other.
	const LOST: float = 16.0
	## Physics frames between two looks at where everybody is.
	const LOOKS_EVERY: int = 10
	## Who goes somewhere this far from where the others go on average goes there by itself.
	const ELSEWHERE: float = 20.0

	var rows: Dictionary = {}      # PlayerUnit or walking building -> Row
	var walkers: Dictionary = {}   # building among them -> WalkingBuildings.Walker
	## What ground all of them can cross, or null if they all travel alike.
	var together: Travel = null
	var passing: Passing = Passing.new()
	var queueing: Queueing = Queueing.new()

	var _looked_at: int = -LOOKS_EVERY
	var _ahead: Dictionary = {}    # who is on the way -> how far ahead of the last
	var _behind: Dictionary = {}   # the same -> how far behind the first
	var _paces: Dictionary = {}    # the same -> speed of the slowest

	## Set how fast somebody goes now.
	func guide(member: Variant, mover: Mover) -> void:
		if Engine.get_physics_frames() - _looked_at >= LOOKS_EVERY:
			_looked_at = Engine.get_physics_frames()
			_look()
		if member is PlayerUnit:
			passing.choose(member, queueing.inside.has(member))
		mover.held = 1.0
		mover.pace = INF
		if queueing.paces.has(member):
			mover.pace = queueing.paces[member]
			return
		if _ahead.has(member):
			mover.held = clampf(1.0 - (_ahead[member] - SLACK) / EASES, SLOWEST, 1.0)
			if passing.passing.has(member):
				mover.held = 1.0
			elif _behind[member] < HURRIES:
				mover.pace = _paces[member]

	func _look() -> void:
		_ahead.clear()
		_behind.clear()
		_paces.clear()
		queueing.clear()
		var standing: Array[PlayerUnit] = []   # who has got there already
		var on_way: Array = []   # [how far it still has to go, who, speed], in its row
		for member: Variant in rows:
			if not is_instance_valid(member):
				continue
			var mover: Mover = null
			if member is PlayerUnit:
				if member.march == self and member.is_alive():
					if member.is_under_way:
						mover = member.mover
					else:
						standing.append(member)
			elif walkers.has(member) and walkers[member].march == self:
				mover = walkers[member].mover
			if mover != null and mover.is_walking():
				on_way.append([0.0, member, mover.own_speed(), mover])
		# Everybody has a place of their own there. To see who is ahead, count to the middle of them.
		var middle := Vector3.ZERO
		for each: Array in on_way:
			middle += each[3].goal() / on_way.size()
		for each: Array in on_way:
			var member: Variant = each[1]
			var is_elsewhere: bool = each[3].goal().distance_to(middle) > ELSEWHERE
			each.append(each[3].distance_left(member.position) if is_elsewhere else (
				each[3].distance_left_to(member.position, middle)))
			each[0] = each[4] - rows[member] * APART
		on_way.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		var first := 0
		var late: Dictionary = {}   # who has yet to pass others -> true
		for i: int in range(on_way.size()):
			if i + 1 < on_way.size() and on_way[i + 1][0] - on_way[i][0] <= LOST:
				continue
			var together := on_way.slice(first, i + 1)
			var pace := INF
			for each: Array in together:
				pace = minf(pace, each[2])
			for each: Array in together:
				_ahead[each[1]] = on_way[i][0] - each[0]
				_behind[each[1]] = each[0] - on_way[first][0]
				_paces[each[1]] = pace
			_find_late(together, late)
			var walkers_there: Array[Queueing.Walker] = []
			for each: Array in together:
				var walker := Queueing.Walker.new()
				walker.who = each[1]
				walker.row = rows[each[1]]
				walker.left = each[4]
				walker.speed = each[2]
				walker.mover = each[3]
				walkers_there.append(walker)
			queueing.line_up(walkers_there)
			first = i + 1
		var bodies: Array[Passing.Body] = []
		if not late.is_empty():
			for each: Array in on_way:
				bodies.append(_body_of(each[1], each[2]))
			for unit: PlayerUnit in standing:
				bodies.append(_body_of(unit, 0.0))
		passing.update(bodies, late)

	## Whoever isn't as far ahead of those behind it in the order as it belongs. together is
	## sorted, the first in front.
	func _find_late(together: Array, late: Dictionary) -> void:
		var last_row := -1
		var ahead_of := {}   # row -> how far the first of the rows behind it still has to go
		for each: Array in together:
			last_row = maxi(last_row, rows[each[1]])
		for row: int in range(last_row):
			for each: Array in together:
				if rows[each[1]] > row:
					ahead_of[row] = each[0]
					break
		for each: Array in together:
			if each[1] is PlayerUnit and each[0] - ahead_of.get(rows[each[1]], INF) > IN_PLACE:
				late[each[1]] = true

	func _body_of(member: Variant, speed: float) -> Passing.Body:
		var body := Passing.Body.new()
		body.who = member
		body.row = rows[member]
		body.at = member.position
		body.speed = speed
		body.left = (walkers[member].mover if walkers.has(member) else member.mover).distance_left(body.at)
		if member is PlayerUnit:
			var unit: PlayerUnit = member
			body.way = unit.mover.facing
			body.travel = unit.travel
			body.spots = unit.bodies()
			if body.spots.size() > 3:
				# Its column is as well described by a few of them.
				var few := PackedVector3Array([body.at])
				for i: int in range(0, body.spots.size(), 2):
					few.append(body.spots[i])
				body.spots = few
			body.half = unit.data.radius if unit.width() <= 1 else unit.width() * 0.5
			if unit.squad != null:
				body.half += Squad.BESIDE
		else:
			body.way = walkers[member].mover.facing
			body.spots = PackedVector3Array([body.at])
			var footprint: Vector2i = member.get_meta("building_data").footprint
			body.half = maxi(footprint.x, footprint.y) * 0.5
		return body


## Everybody, those in front first.
var order: Array[PlayerUnit] = []
var march: March = March.new()
## Where they look, or zero if it doesn't matter.
var front: Vector3 = Vector3.ZERO

## How far back the last of them stand.
var _depth: float = 0.0
var _spots: Dictionary = {}    # PlayerUnit -> Vector3


## A group that is sent to a spot and is to look towards a side there.
func _init(group: Array[PlayerUnit], at: Vector3, p_front: Vector3) -> void:
	var rows: Dictionary = {}   # Row -> Array[PlayerUnit]
	for unit: PlayerUnit in group:
		var row := row_of(unit)
		march.rows[unit] = row
		if not rows.has(row):
			rows[row] = []
		rows[row].append(unit)
	for row: int in Row.values():
		order.append_array(rows.get(row, []))
	if rows.size() < 2:
		# Those that close the way get their place from StandPlanner.
		var loose := order.filter(func(unit: PlayerUnit) -> bool: return unit.block == null)
		var places := Shelter.places(at, loose.size(), UnitManager.POST_SPACING)
		for unit: PlayerUnit in order:
			_spots[unit] = at if unit.block != null else places[loose.find(unit)]
		# Lines stand beside each other, and all others around the spot.
		var is_line := LINES.has(rows.keys()[0]) if not rows.is_empty() else false
		_depth = 0.5 if is_line or order.is_empty() else sqrt(order.size()) * SPACING
		for unit: PlayerUnit in order:
			_depth = maxf(_depth, unit.width() * 0.5)
		return
	front = _straighten(p_front, at)
	var depth := 0.0
	var is_first := true
	for row: int in Row.values():
		if not rows.has(row):
			continue
		var members: Array = rows[row]
		var is_line := LINES.has(row)
		var thick := 1.0
		if is_line:
			for unit: PlayerUnit in members:
				thick = maxf(thick, unit.width())
		if not is_first:
			depth += thick * 0.5 + GAP
		is_first = false
		if is_line:
			_place_line(members, at, depth)
			depth += thick * 0.5
		else:
			depth = _place_loose(members, at, depth) + SPACING * 0.5
	_depth = depth


## Where a unit goes.
func spot_of(unit: PlayerUnit) -> Vector3:
	return _spots[unit]


## The middle of a place behind everybody, for something that takes up so much room from front
## to back. way is where they look.
func spot_behind(at: Vector3, way: Vector3, room: float) -> Vector3:
	return _go(at, -(way if front == Vector3.ZERO else front), _depth + GAP + room * 0.5)


static func row_of(unit: PlayerUnit) -> Row:
	var attack := AttackAbility.of(unit.data)
	if attack == null:
		return Row.HELPERS
	if unit.wall != null:
		return Row.SHIELD_WALL if unit.block != null else Row.SHIELDS
	var is_blast := attack.is_sweep() and attack.look != null
	if unit.block != null:
		return Row.BLAST_LINE if is_blast else Row.SHOOTER_LINE if attack.is_ranged() else Row.MELEE_LINE
	return Row.SHOOTERS if attack.is_ranged() or is_blast else Row.MELEE


## Lines go on beside each other by themselves, see StandPlanner. Squares stand at their ends.
func _place_line(members: Array, at: Vector3, depth: float) -> void:
	var along := 0.0
	for unit: PlayerUnit in members:
		if not unit.block.is_square:
			along += unit.block.line_length
			_put(unit, at, depth, 0.0)
	var ends: Array[float] = [along * 0.5, along * 0.5]
	var squares := members.filter(func(unit: PlayerUnit) -> bool: return unit.block.is_square)
	if along == 0.0 and squares.size() % 2 == 1:
		# One of them is in the middle.
		var middle: PlayerUnit = squares.pop_front()
		_put(middle, at, depth, 0.0)
		ends = [middle.width() * 0.5, middle.width() * 0.5]
	for i: int in range(squares.size()):
		var side := i % 2
		var wide: float = squares[i].width()
		_put(squares[i], at, depth, (ends[side] + wide * 0.5) * (1.0 if side == 0 else -1.0))
		ends[side] += wide


## Returns how far back the last of them stand.
func _place_loose(members: Array, at: Vector3, depth: float) -> float:
	var wide := clampi(ceili(sqrt(members.size() * 3.0)), 3, WIDEST)
	var crowded: Array = []
	for i: int in range(members.size()):
		var in_row := mini(members.size() - i / wide * wide, wide)
		var is_there := _put(members[i], at, depth + i / wide * SPACING, (
			(i % wide) - (in_row - 1) * 0.5) * SPACING)
		if not is_there:
			crowded.append(members[i])
	_spread(crowded, members, at)
	return depth + (members.size() - 1) / wide * SPACING


## Those for whom a wall is in the way get places close to where they stopped that nobody has.
func _spread(crowded: Array, members: Array, at: Vector3) -> void:
	if crowded.is_empty():
		return
	var free := Shelter.places(at, order.size() * 2 + 8, SPACING)
	for unit: PlayerUnit in members:
		if unit not in crowded:
			free = _without(free, _spots[unit])
	for unit: PlayerUnit in crowded:
		if free.is_empty():
			return
		var best := free[0]
		for spot: Vector3 in free:
			if spot.distance_to(_spots[unit]) < best.distance_to(_spots[unit]):
				best = spot
		_spots[unit] = best
		free = _without(free, best)


static func _without(spots: Array[Vector3], taken: Vector3) -> Array[Vector3]:
	return spots.filter(func(spot: Vector3) -> bool:
		return spot.distance_to(taken) >= SPACING * 0.7)


## As far back and to the side as nothing is in the way. Returns false if something is.
func _put(unit: PlayerUnit, at: Vector3, back: float, side: float) -> bool:
	var across := Vector3(-front.z, 0.0, front.x)
	_spots[unit] = _go(_go(at, -front, back), across * signf(side), absf(side))
	return _spots[unit].distance_to(at - front * back + across * side) < 0.1


static func _go(from: Vector3, way: Vector3, far: float) -> Vector3:
	var gone := 0.0
	var result := from
	var may_pass := Shelter.is_gap(BuildGrid.world_to_cell(from))
	while gone < far:
		gone = minf(gone + 0.5, far)
		var next := from + way * gone
		var cell := BuildGrid.world_to_cell(next)
		if not BuildGrid.contains(cell) or not BuildGrid.is_free(cell) or Terrain.map.is_closed(cell):
			break
		# The other side of a gap is another place.
		var is_gap := Shelter.is_gap(cell)
		if is_gap and not may_pass:
			break
		may_pass = is_gap
		result = next
	return result


## Lines run along the cells, and from side to side in a gap. Whoever stands behind one has to
## look the same way.
func _straighten(way: Vector3, at: Vector3) -> Vector3:
	for unit: PlayerUnit in order:
		if unit.block != null:
			var axis := StandPlanner.axis_at(
				at, unit.block.line_length, Vector2(-way.x, -way.z))
			var across := Vector3(axis.y, 0.0, axis.x)
			return across if across.dot(way) >= 0.0 else -across
	return way


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

## What one unit has to know of it. The others may have other orders by now.
func save_for(unit: PlayerUnit, links: SaveLinks) -> Dictionary:
	return {
		"spot": spot_of(unit), "front": front,
		"march": links.place_of_shared(march),
	}


static func restored_for(unit: PlayerUnit, saved: Dictionary, links: SaveLinks) -> Formation:
	var nobody: Array[PlayerUnit] = []
	var result := Formation.new(nobody, saved["spot"], saved["front"])
	result.order = [unit]
	result.front = saved["front"]
	result.march = links.shared_at(saved["march"]) as March
	result._spots[unit] = saved["spot"]
	return result
