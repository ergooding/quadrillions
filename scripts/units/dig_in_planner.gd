## DigInPlanner — works out the ring that an army forms when it digs in. Used by UnitManager.
##
## The ring is closed: natives don't pass between cells that touch at a corner. Cliffs, rocks,
## lakes and buildings are part of it where they are in the way, so nobody is needed there.
## Those who fight hand to hand stand in the ring as far as they are enough, the rest inside.
class_name DigInPlanner
extends RefCounted

const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
## The inside of a ring is never larger than this many cells.
const MOST_INSIDE: int = 400
## A ring is no wider than this many times what its line closes in on open ground, or an army
## would spread over a whole valley where cliffs do most of the work.
const WIDEST: float = 1.5
## If there are too few squads, each closes up to this many times the cells of its line.
const STRETCH: int = 2


## A plan for units around a spot, or null if none of them can close the way. taken are cells
## of other units, as the keys. natives_go is which way the natives go there: the strongest
## squad faces them.
static func plan(
		group: Array[PlayerUnit], at: Vector3, natives_go: Vector2, taken: Dictionary) -> DigInPlan:
	var ring: Array[PlayerUnit] = []
	var inside: Array[PlayerUnit] = []
	for unit: PlayerUnit in group:
		if unit.block == null or (unit.weapon != null and unit.weapon.ability.is_ranged()):
			inside.append(unit)
		else:
			ring.append(unit)
	var grown := _grow(at, taken)
	var size := _fit(grown, _line_of(ring), _room_for(inside))
	# Too few, so some of those who shoot help to close the ring.
	while size == 0:
		var next := -1
		for i: int in range(inside.size()):
			if inside[i].block != null:
				next = i
		if next < 0:
			break
		ring.append(inside.pop_at(next))
		size = _fit(grown, _line_of(ring), _room_for(inside))
	if ring.is_empty():
		return null
	if size == 0:
		# Everybody spreads out, and stands closer together inside.
		var room := _room_for(inside)
		size = _fit(grown, _line_of(ring) * STRETCH, room, true)
		while size == 0 and room > 1:
			room -= 1
			size = _fit(grown, _line_of(ring) * STRETCH, room, true)
	if size == 0:
		return null
	return _arrange(grown.cells.slice(0, size), ring, inside, natives_go, taken)


## Free cells around a spot, the closest first, and how many cells close the first so many of
## them in, as {"cells": Array[Vector2i], "edges": PackedInt32Array}.
static func _grow(at: Vector3, taken: Dictionary) -> Dictionary:
	var start := BuildGrid.nearest_free_cell(BuildGrid.world_to_cell(at))
	var cells: Array[Vector2i] = []
	var edges := PackedInt32Array()
	var edge: Dictionary = {start: true}
	var inside: Dictionary = {}
	while cells.size() < MOST_INSIDE and not edge.is_empty():
		var next: Vector2i = start
		var nearest := INF
		for cell: Vector2i in edge:
			var distance := float((cell - start).length_squared())
			if distance < nearest:
				nearest = distance
				next = cell
		edge.erase(next)
		inside[next] = true
		cells.append(next)
		for side: Vector2i in SIDES:
			var beside := next + side
			if not inside.has(beside) and BuildGrid.is_free(beside) and not taken.has(beside):
				edge[beside] = true
		edges.append(edge.size())
	return {"cells": cells, "edges": edges}


## How many cells the inside gets: as many as a line of this length can close in, or the least
## that is enough. 0 if there is no such ring.
static func _fit(grown: Dictionary, line: int, room: int, is_least: bool = false) -> int:
	var edges: PackedInt32Array = grown.edges
	var best := 0
	# On open ground a line of n cells closes in about n * n / 8.
	var most := maxi(ceili(WIDEST * line * line / 8.0), room)
	for i: int in range(maxi(room, 1) - 1, mini(edges.size(), most)):
		if edges[i] > 0 and edges[i] <= line:
			best = i + 1
			if is_least:
				break
	return best


static func _line_of(group: Array[PlayerUnit]) -> int:
	var result := 0
	for unit: PlayerUnit in group:
		result += unit.block.line_length
	return result


static func _room_for(group: Array[PlayerUnit]) -> int:
	var result := 0
	for unit: PlayerUnit in group:
		result += _cells_for(unit)
	return result


## How many cells a unit takes up inside the ring.
static func _cells_for(unit: PlayerUnit) -> int:
	if unit.block != null:
		return unit.block.cell_count()
	return maxi(roundi(4.0 * unit.data.radius * unit.data.radius), 1)


static func _arrange(
		cells: Array[Vector2i], ring: Array[PlayerUnit], inside: Array[PlayerUnit],
		natives_go: Vector2, taken: Dictionary) -> DigInPlan:
	var result := DigInPlan.new()
	var size := cells.size()
	var is_inside: Dictionary = {}
	var sum := Vector2.ZERO
	for cell: Vector2i in cells:
		is_inside[cell] = true
		sum += Vector2(cell) + Vector2.ONE * 0.5
	var middle := sum / size
	result.camp.center = Vector3(middle.x, 0.0, middle.y)

	# The strongest first, with the middle of its part towards the natives.
	ring.sort_custom(func(a: PlayerUnit, b: PlayerUnit) -> bool:
		return a.max_health() > b.max_health())
	var line := _line_of(ring)
	var ahead := (-natives_go).angle() if natives_go != Vector2.ZERO else 0.0
	var from := ahead - TAU * ring[0].block.line_length / line * 0.5
	var edge := _edge_of(is_inside, taken)
	edge.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return _turn(a, middle, from) < _turn(b, middle, from))
	var before := 0
	for unit: PlayerUnit in ring:
		var first := edge.size() * before / line
		before += unit.block.line_length
		var part: Array[Vector2i] = []
		part.assign(edge.slice(first, edge.size() * before / line))
		if part.is_empty():
			inside.append(unit)   # the ring is so short that nobody else fits in
			continue
		result.stands[unit] = part
		result.posts[unit] = _post_on(part, unit)

	# Row by row, so that a squad stands in a line there too.
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.x < b.x if a.y == b.y else a.y < b.y)
	var used := 0
	for unit: PlayerUnit in inside:
		var part: Array[Vector2i] = []
		for i: int in range(mini(_cells_for(unit), size)):
			part.append(cells[(used + i) % size])
		used += part.size()
		var spot := Vector3.ZERO
		for cell: Vector2i in part:
			spot += BuildGrid.cell_to_world_center(cell, Vector2i.ONE)
		result.posts[unit] = spot / part.size()
		# What is wide just stands there. It is behind the ring anyway.
		if unit.block != null and not unit.block.is_square:
			result.stands[unit] = part
			result.posts[unit] = BuildGrid.cell_to_world_center(part[part.size() / 2], Vector2i.ONE)
	return result


## Where a unit stands to close some cells of the ring: in the middle of them, or for one wider
## than a cell the nearest spot with enough room.
static func _post_on(cells: Array[Vector2i], unit: PlayerUnit) -> Vector3:
	var middle := BuildGrid.cell_to_world_center(cells[cells.size() / 2], Vector2i.ONE)
	if not unit.block.is_square:
		return middle
	var sum := Vector3.ZERO
	for cell: Vector2i in cells:
		sum += BuildGrid.cell_to_world_center(cell, Vector2i.ONE)
	return NavManager.standable(sum / cells.size(), unit.travel)


## The cells that close an area in and that somebody has to stand on.
static func _edge_of(is_inside: Dictionary, taken: Dictionary) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var seen: Dictionary = {}
	for cell: Vector2i in is_inside:
		for side: Vector2i in SIDES:
			var beside := cell + side
			if (
				not is_inside.has(beside) and not seen.has(beside)
				and BuildGrid.is_free(beside) and not taken.has(beside)
			):
				seen[beside] = true
				result.append(beside)
	return result


## How far around a middle a cell is from a direction, from 0 to TAU.
static func _turn(cell: Vector2i, middle: Vector2, from: float) -> float:
	return fposmod((Vector2(cell) + Vector2.ONE * 0.5 - middle).angle() - from, TAU)
