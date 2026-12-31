## Travel — a way to get around: what ground somebody can cross, how fast, and how much room
## they need. A setting of MoveAbility for the player's units, shared by all that move alike.
## NavManager finds ways with it, and Mover slows down by it.
class_name Travel
extends Resource

@export var id: String = ""
@export var display_name: String = ""

## What to tell the player when somebody can't get to a spot.
@export var limits: String = ""

## A square of this many cells must fit through.
@export var width: int = 1

## True for those who can ride on elevators.
@export var rides: bool = true

## What is left of the speed on a kind of ground, as terrain id -> share. 0 can't be crossed.
## Without an entry open ground is crossed at full speed, and closed ground not at all.
@export var paces: Dictionary = {}

## Closed ground that paces has a share for is climbed where it isn't higher than this, in
## world units. Whoever climbs can't fight. One level of the map is 2.5.
@export var climbs: float = 0.0

## Water that paces has a share for is waded through where it isn't deeper than this, in world
## units. Everybody who wades has the same limit. See MapData.depth_at.
@export var wades: float = 0.0

## What is left of the speed through scattered things that block others, as scenery id ->
## share. Whoever walks through breaks them down for good.
@export var breaks: Dictionary = {}


## True if the way is the same as for everybody on foot, so that a navmesh knows it. There is one
## with and one without the shallow water.
func is_plain() -> bool:
	return width <= 1 and climbs == 0.0 and breaks.is_empty() and not paces.values().has(0.0)


## The share of the speed that is left on a cell of the map, or 0 if there is no way through.
func pace_on(cell: Vector2i) -> float:
	if not BuildGrid.contains(cell):
		return 0.0
	var map := Terrain.map
	var type := map.type_at(cell)
	var result: float = paces.get(type.id, 0.0 if type.is_closed else 1.0)
	if type.is_closed and result > 0.0:
		if type.material.is_liquid:
			if map.depth_at(cell) > wades:
				return 0.0
		elif map.drop_at(cell) > climbs:
			return 0.0
	if result > 0.0 and map.is_blocked(cell):
		result *= breaks.get(map.scenery_at(cell).id, 0.0)
	return result


## The share that is left with its middle at a spot where it already is. Never nothing.
func pace_at(at: Vector3) -> float:
	var result := 1.0
	for cell: Vector2i in cells_at(at):
		var pace := pace_on(cell)
		if pace > 0.0:
			result = minf(result, pace)
	return result


## True if somebody there is on a cliff.
func is_climbing(at: Vector3) -> bool:
	if climbs == 0.0:
		return false
	return cells_at(at).any(func(cell: Vector2i) -> bool:
		var type := Terrain.map.type_at(cell)
		return type.is_closed and not type.material.is_liquid)


## The cells of the map that something this wide covers with its middle at a spot.
func cells_at(at: Vector3) -> Array[Vector2i]:
	if width <= 1:
		return [BuildGrid.world_to_cell(at)]
	var half := Vector2.ONE * (width * 0.5 - 0.1)
	var first := Vector2i((Vector2(at.x, at.z) - half).floor())
	var last := Vector2i((Vector2(at.x, at.z) + half).floor())
	var result: Array[Vector2i] = []
	for x: int in range(first.x, last.x + 1):
		for y: int in range(first.y, last.y + 1):
			if BuildGrid.contains(Vector2i(x, y)):
				result.append(Vector2i(x, y))
	return result


## The way that all of a group can go: only over ground that each of them can cross, as slow as
## the slowest there.
static func together(group: Array[Travel]) -> Travel:
	var result := Travel.new()
	result.climbs = INF
	result.wades = INF
	for travel: Travel in group:
		result.width = maxi(result.width, travel.width)
		result.climbs = minf(result.climbs, travel.climbs)
		result.wades = minf(result.wades, travel.wades)
		result.rides = result.rides and travel.rides
		for type: String in travel.paces:
			result.paces[type] = minf(result.paces.get(type, INF), travel.paces[type])
	var all_break: Dictionary = group[0].breaks.duplicate()
	for travel: Travel in group:
		for thing: String in all_break.keys():
			if not travel.breaks.has(thing):
				all_break.erase(thing)
	result.breaks = all_break
	var ids := PackedStringArray()
	for travel: Travel in group:
		if travel.id not in ids:
			ids.append(travel.id)
	ids.sort()
	result.id = "+".join(ids)
	return result


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

## One that together made. The others are data files.
static func save_together(travel: Travel) -> Dictionary:
	if travel == null:
		return {}
	return SaveLinks.pick(travel, [&"id", &"limits", &"width", &"rides", &"climbs", &"wades", &"paces", &"breaks"])


static func restore_together(saved: Dictionary) -> Travel:
	if saved.is_empty():
		return null
	var result := Travel.new()
	SaveLinks.put(
		result, [&"id", &"limits", &"width", &"rides", &"climbs", &"wades", &"paces", &"breaks"], saved)
	return result
