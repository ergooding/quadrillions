## Shelter — finds places near a spot that are on the same side of the walls. Used wherever units
## or walking buildings are given a place, so that a group stops inside the walls it was sent to.
##
## What counts is how far it is to walk from the spot. Going through a gap counts as a long way,
## so the other side of a gate is only used once there is no room left on this one.
class_name Shelter
extends RefCounted

const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
## An opening that is no wider than this many cells is a gap.
const GAP_WIDTH: int = 3
## Going into one counts like this many more cells.
const GAP_COST: int = 12
## No more cells than this are looked at.
const MOST_CELLS: int = 4000
## A place may be this many times as far to walk as in a straight line, and a bit, before it
## counts as being behind something.
const DETOUR: float = 1.5
const DETOUR_MARGIN: float = 2.0
## Shares of the usual distance to each other that units move together to for room.
const SQUEEZES: Array[float] = [0.75, 0.56]

var _at: Vector3
var _walks: Dictionary = {}   # cell -> how far it is to walk, in cells


## Look at everything within reach of a spot, in cells. With a travel, only at what is open to it.
func _init(at: Vector3, reach: float, travel: Travel = null) -> void:
	_at = at
	var start := BuildGrid.world_to_cell(snap(at))
	var slots: Array[Array] = [[start]]
	var gaps: Dictionary = {start: is_gap(start)}
	var away := 0
	while away < slots.size() and _walks.size() < MOST_CELLS:
		for cell: Vector2i in slots[away]:
			if _walks.has(cell):
				continue
			_walks[cell] = away
			for side: Vector2i in SIDES:
				var next := cell + side
				if _walks.has(next) or not BuildGrid.is_free(next) or (next - start).length() > reach:
					continue
				if travel != null and travel.pace_on(next) == 0.0:
					continue
				if not gaps.has(next):
					gaps[next] = is_gap(next)
				var step := away + 1 + (GAP_COST if gaps[next] and not gaps[cell] else 0)
				while slots.size() <= step:
					slots.append([])
				slots[step].append(next)
		away += 1


## The cells that can be reached, the shortest walk first.
func cells() -> Array:
	return _walks.keys()


## How much further a cell is than it looks, in cells: 0 on the same side of the walls, and INF
## if it is out of reach.
func detour(cell: Vector2i) -> float:
	if not _walks.has(cell):
		return INF
	var straight := BuildGrid.cell_to_world_center(cell, Vector2i.ONE).distance_to(_at)
	return maxf(_walks[cell] - straight * DETOUR - DETOUR_MARGIN, 0.0)


## Places for so many around a spot, the best first. In the open they fill outward in a spiral,
## like the seeds of a sunflower. Between walls they move closer together before anybody has to
## go to the other side.
static func places(at: Vector3, count: int, spacing: float) -> Array[Vector3]:
	at = snap(at)
	var result: Array[Vector3] = [at]
	if count <= 1:
		return result
	# Mostly there is room for all of them close by.
	var few := count + count / 4 + 4
	var found := _spiral(Shelter.new(at, spacing * sqrt(few) + 2.0), few, spacing)
	if _sheltered(found) < count:
		var tries := count * 4 + 60
		var shelter := Shelter.new(at, spacing * sqrt(tries) + 2.0)
		found = _spiral(shelter, tries, spacing)
		for share: float in SQUEEZES:
			if _sheltered(found) >= count:
				break
			found = _spiral(shelter, tries, spacing * share)
	found.sort_custom(_is_better)
	result.clear()
	for i: int in range(count):
		# If there is no room at all, they share places.
		result.append(found[i % found.size()][1])
	return result


## The places of a spiral that can be reached, as [how far they are, place, detour].
static func _spiral(shelter: Shelter, tries: int, spacing: float) -> Array[Array]:
	var result: Array[Array] = []
	for i: int in range(tries):
		var out := spacing * sqrt(i)
		var turn := i * 2.4
		var place := shelter._at + Vector3(cos(turn), 0.0, sin(turn)) * out
		var extra := shelter.detour(BuildGrid.world_to_cell(place))
		if extra < INF:
			result.append([out + extra, place, extra])
	return result


static func _sheltered(found: Array[Array]) -> int:
	return found.filter(func(place: Array) -> bool: return place[2] == 0.0).size()


static func _is_better(a: Array, b: Array) -> bool:
	return a[0] < b[0]


## A spot, or the middle of the free cell closest to it if something is there. A click on a wall
## means the side of it that is closer.
static func snap(at: Vector3) -> Vector3:
	var middle := BuildGrid.world_to_cell(at)
	if BuildGrid.is_free(middle):
		return at
	var rough := BuildGrid.nearest_free_cell(middle)
	var reach := maxi(absi(rough.x - middle.x), absi(rough.y - middle.y)) + 1
	var best := BuildGrid.cell_to_world_center(rough, Vector2i.ONE)
	for x: int in range(middle.x - reach, middle.x + reach + 1):
		for y: int in range(middle.y - reach, middle.y + reach + 1):
			var center := BuildGrid.cell_to_world_center(Vector2i(x, y), Vector2i.ONE)
			if center.distance_to(at) < best.distance_to(at) and BuildGrid.is_free(Vector2i(x, y)):
				best = center
	return best


## True if there is something closed on both sides of a cell, close together.
static func is_gap(cell: Vector2i) -> bool:
	return width_at(cell, GAP_WIDTH) <= GAP_WIDTH


## How many cells it is from one closed side to the other where that is shortest, or one more than
## most. Shallow water is only open to those who go through it.
static func width_at(cell: Vector2i, most: int, wades: bool = false) -> int:
	return mini(
		_width_along(cell, Vector2i.RIGHT, most, wades),
		_width_along(cell, Vector2i.DOWN, most, wades))


static func _width_along(cell: Vector2i, axis: Vector2i, most: int, wades: bool) -> int:
	var wide := 1
	for way: Vector2i in [axis, -axis]:
		var next := cell + way
		while wide <= most and (
			BuildGrid.is_free(next) or (wades and NavManager.is_shallow(next))
		):
			wide += 1
			next += way
	return wide
