## StandPlanner — works out which cells a unit with a BlockAbility closes when it is sent to a
## spot. Used by UnitManager only. The route preview shows the result before the unit moves.
class_name StandPlanner
extends RefCounted

const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
## How many cells are looked at for one that is free.
const MOST_TRIED: int = 1500
## How far from its spot a square may end up, in cells.
const SQUARE_REACH: float = 24.0


## Which way a line at a spot runs: from one side of a gap to the other, or else across the
## natives' way there.
static func axis_at(at: Vector3, length: int, natives_go: Vector2) -> Vector2i:
	var cell := BuildGrid.nearest_free_cell(BuildGrid.world_to_cell(at))
	var fits_x := _is_gap(cell, Vector2i.RIGHT, length)
	var fits_y := _is_gap(cell, Vector2i.DOWN, length)
	if fits_x != fits_y:
		return Vector2i.RIGHT if fits_x else Vector2i.DOWN
	return Vector2i.DOWN if absf(natives_go.x) > absf(natives_go.y) else Vector2i.RIGHT


## The cells for a line near a spot. taken are those of other units, as the keys: a further
## line goes on at the end of the first or, if there is no room, behind it. Empty if there is
## no room anywhere near. natives_go is which way the natives go there: a line goes behind the
## others rather than in front of them. abreast is how many cells fill up side by side before that.
static func find(
		at: Vector3, length: int, axis: Vector2i, taken: Dictionary,
		natives_go: Vector2 = Vector2.ZERO, abreast: int = 1) -> Array[Vector2i]:
	var start := BuildGrid.nearest_free_cell(BuildGrid.world_to_cell(at))
	# Cells by how far they are, along the line first. Walls are not passed, and gaps only if
	# there is no room on this side.
	var slots: Array[Array] = [[start]]
	var seen := {start: true}
	var tried := 0
	var away := 0
	var behind := maxi(length, abreast / 2)
	while away < slots.size() and tried < MOST_TRIED:
		for cell: Vector2i in slots[away]:
			tried += 1
			if not taken.has(cell):
				return _line_through(cell, length, axis, taken)
			for side: Vector2i in SIDES:
				var next := cell + side
				if seen.has(next) or not BuildGrid.is_free(next):
					continue
				seen[next] = true
				var step := away + (1 if side.abs() == axis else behind)
				if Vector2(side).dot(natives_go) < 0.0 and side.abs() != axis:
					step += 1
				if Shelter.is_gap(next) and not Shelter.is_gap(cell):
					step += Shelter.GAP_COST
				while slots.size() <= step:
					slots.append([])
				slots[step].append(next)
		away += 1
	return []


## The cells of a square near a spot, for something that wide. Empty if there is no room. With a
## travel, only where it can go: wheels don't stand in mire.
static func find_square(
		at: Vector3, width: int, taken: Dictionary, travel: Travel = null) -> Array[Vector2i]:
	var start := at if travel == null else NavManager.standable(Shelter.snap(at), travel)
	var shelter := Shelter.new(start, SQUARE_REACH, travel)
	var best := Rect2i()
	var best_distance := INF
	for cell: Vector2i in shelter.cells():
		var detour := shelter.detour(cell)
		var away := BuildGrid.cell_to_world_center(cell, Vector2i.ONE).distance_to(at) + detour
		if away > best_distance + width:
			continue
		for x: int in range(cell.x - width + 1, cell.x + 1):
			for y: int in range(cell.y - width + 1, cell.y + 1):
				var area := Rect2i(x, y, width, width)
				var distance := detour + (
					BuildGrid.cell_to_world_center(area.position, area.size).distance_to(at))
				if distance < best_distance and _is_all_free(area, taken, travel):
					best = area
					best_distance = distance
	return cells_of(best)


static func cells_of(area: Rect2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			result.append(Vector2i(x, y))
	return result


static func _is_all_free(area: Rect2i, taken: Dictionary, travel: Travel) -> bool:
	for cell: Vector2i in cells_of(area):
		if taken.has(cell) or not BuildGrid.is_free(cell):
			return false
		if travel != null and travel.pace_on(cell) == 0.0:
			return false
	return true


## A line with a cell in the middle, moved up to a wall if one is close to its end, so that no
## small hole is left there.
static func _line_through(
		cell: Vector2i, length: int, axis: Vector2i, taken: Dictionary) -> Array[Vector2i]:
	var before := _room(cell, -axis, length + length, taken)
	var after := _room(cell, axis, length + length, taken)
	var size := mini(before + 1 + after, length)
	var first := clampi(size / 2, size - 1 - after, before)
	var hole_before := before - first
	var hole_after := after - (size - 1 - first)
	if hole_before > 0 and hole_after > 0 and mini(hole_before, hole_after) <= length / 2:
		first += hole_before if hole_before <= hole_after else -hole_after
		first = clampi(first, 0, size - 1)
	var result: Array[Vector2i] = []
	for i: int in range(size):
		result.append(cell + axis * (i - first))
	return result


## The area that some cells lie in.
static func bounds_of(cells: Array[Vector2i]) -> Rect2i:
	if cells.is_empty():
		return Rect2i()
	var result := Rect2i(cells[0], Vector2i.ONE)
	for cell: Vector2i in cells:
		result = result.merge(Rect2i(cell, Vector2i.ONE))
	return result


## True if there is something closed on both sides, no further apart than a length.
static func _is_gap(cell: Vector2i, axis: Vector2i, length: int) -> bool:
	return _room(cell, axis, length, {}) + _room(cell, -axis, length, {}) + 1 <= length


## How many free cells follow a cell in a direction.
static func _room(cell: Vector2i, way: Vector2i, most: int, taken: Dictionary) -> int:
	var room := 0
	while room < most:
		var next := cell + way * (room + 1)
		if taken.has(next) or not BuildGrid.is_free(next):
			break
		room += 1
	return room
