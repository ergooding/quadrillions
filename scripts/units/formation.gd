## Formation — how a group that is sent somewhere together arranges itself: who fights hand to
## hand in front, who shoots behind them, and who doesn't fight last. UnitOrders makes one for
## each order. On the way, a March keeps the same order.
class_name Formation
extends RefCounted

## From the front to the back. Within the first and the third, those that close the way.
enum Row { MELEE_LINE, MELEE, SHOOTER_LINE, SHOOTERS, HELPERS }

## Room between two rows, and between two in a row that don't close the way, in cells.
const GAP: float = 0.5
const SPACING: float = 1.0
## No more than this many of those stand side by side.
const WIDEST: int = 10


## Who goes ahead of whom on the way.
class March:
	## A unit that is further ahead than it should be goes this much slower at most, and slows
	## down fully once it is so many cells too far.
	const SLOWEST: float = 0.25
	const EASES: float = 3.0
	## It only minds those this close to it, who are going to the same place.
	const NEAR: float = 14.0
	const SAME_PLACE: float = 12.0
	## So much further back is each row.
	const APART: float = 1.0

	var rows: Dictionary = {}   # PlayerUnit -> Row

	## The share of its speed that a unit goes with, so that rows in front of it stay there.
	func pace_of(unit: PlayerUnit) -> float:
		if not unit.is_under_way or not unit.mover.is_walking():
			return 1.0
		var left := unit.mover.distance_left(unit.position)
		var ahead := 0.0
		for other: PlayerUnit in rows:
			if (
				rows[other] < rows[unit] and other.march == self and other.is_alive()
				and other.is_under_way and other.mover.is_walking()
				and other.position.distance_to(unit.position) <= NEAR
				and other.mover.goal().distance_to(unit.mover.goal()) <= SAME_PLACE
			):
				ahead = maxf(ahead, other.mover.distance_left(other.position) + (
					(rows[unit] - rows[other]) * APART - left))
		return clampf(1.0 - ahead / EASES, SLOWEST, 1.0)


## Everybody, those in front first.
var order: Array[PlayerUnit] = []
var march: March = March.new()
## Where they look, or zero if it doesn't matter.
var front: Vector3 = Vector3.ZERO

var _spots: Dictionary = {}    # PlayerUnit -> Vector3
var _places: Dictionary = {}   # PlayerUnit -> place around that spot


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
		for i: int in range(order.size()):
			_spots[order[i]] = at
			_places[order[i]] = i
		return
	front = _straighten(p_front, at)
	var depth := 0.0
	var is_first := true
	for row: int in Row.values():
		if not rows.has(row):
			continue
		var members: Array = rows[row]
		var is_line: bool = row in [Row.MELEE_LINE, Row.SHOOTER_LINE]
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


## Where a unit goes, and its place around there if it shares that with others.
func spot_of(unit: PlayerUnit) -> Vector3:
	return _spots[unit]


func place_of(unit: PlayerUnit) -> int:
	return _places[unit]


static func row_of(unit: PlayerUnit) -> Row:
	var attack := AttackAbility.of(unit.data)
	if attack == null:
		return Row.HELPERS
	if unit.block != null:
		return Row.SHOOTER_LINE if attack.is_ranged() else Row.MELEE_LINE
	return Row.SHOOTERS if attack.is_ranged() else Row.MELEE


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
	for i: int in range(members.size()):
		var in_row := mini(members.size() - i / wide * wide, wide)
		_put(members[i], at, depth + i / wide * SPACING, (
			(i % wide) - (in_row - 1) * 0.5) * SPACING)
	return depth + (members.size() - 1) / wide * SPACING


## As far back and to the side as nothing is in the way.
func _put(unit: PlayerUnit, at: Vector3, back: float, side: float) -> void:
	var across := Vector3(-front.z, 0.0, front.x)
	_spots[unit] = _go(_go(at, -front, back), across * signf(side), absf(side))
	_places[unit] = 0


static func _go(from: Vector3, way: Vector3, far: float) -> Vector3:
	var gone := 0.0
	var result := from
	while gone < far:
		gone = minf(gone + 0.5, far)
		var next := from + way * gone
		var cell := BuildGrid.world_to_cell(next)
		if not BuildGrid.contains(cell) or not BuildGrid.is_free(cell) or Terrain.map.is_closed(cell):
			break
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
		"spot": spot_of(unit), "place": place_of(unit), "front": front,
		"march": links.place_of_shared(march),
	}


static func restored_for(unit: PlayerUnit, saved: Dictionary, links: SaveLinks) -> Formation:
	var nobody: Array[PlayerUnit] = []
	var result := Formation.new(nobody, saved["spot"], saved["front"])
	result.order = [unit]
	result.front = saved["front"]
	result.march = links.shared_at(saved["march"]) as March
	result._spots[unit] = saved["spot"]
	result._places[unit] = saved["place"]
	return result
