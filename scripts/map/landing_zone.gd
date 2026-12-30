## LandingZone — the circle in which the Town Hall can land at the start of a run, and what the
## player would have there. MapRecipe has the numbers. CircleScreen places it, and LandingScreen
## shows it.
class_name LandingZone
extends RefCounted


## What there is around a spot.
class Survey:
	## What the deposits in the building area hold, as resource id -> amount. Like everything
	## here, only what lies in the circle, because the player sees nothing else.
	var deposits: Dictionary = {}
	## Cells in it that can be built on, also over loose rocks and trees.
	var room: int = 0
	## Cells to the edge of the nearest settlement that the player knows of, or -1 for none.
	var natives: int = -1


var data: BuildingData = null
## The cell in the middle of the circle.
var middle: Vector2i = Vector2i.ZERO
var _map: MapData = null


func _init(map: MapData, town_hall: BuildingData, p_middle: Vector2i) -> void:
	_map = map
	middle = p_middle
	data = town_hall


## The middle of the circle on flat ground.
func center() -> Vector3:
	return BuildGrid.cell_to_world_center(middle, Vector2i.ONE)


## True if a cell is within the circle. There may still be no room to land on it.
func has_cell(cell: Vector2i) -> bool:
	return Vector2(cell - middle).length() <= _map.recipe.landing_radius


## Why the Town Hall can't land with its middle on a cell, or "".
func problem(cell: Vector2i) -> String:
	var footprint := footprint_at(cell)
	for corner: Vector2i in [
		footprint.position, footprint.end - Vector2i.ONE,
		Vector2i(footprint.position.x, footprint.end.y - 1),
		Vector2i(footprint.end.x - 1, footprint.position.y),
	]:
		if not has_cell(corner):
			return "That is outside the circle."
	var around := footprint.grow(_map.recipe.landing_room)
	for x: int in range(around.position.x, around.end.x):
		for y: int in range(around.position.y, around.end.y):
			var at := Vector2i(x, y)
			if not BuildGrid.contains(at) or _map.is_closed(at) or not _is_reachable(at):
				return "There is not enough open ground to land."
	return ""


## In how many cells the middle of the Town Hall can be.
func count_spots() -> int:
	var result := 0
	var reach := ceili(_map.recipe.landing_radius)
	for y: int in range(middle.y - reach, middle.y + reach + 1):
		for x: int in range(middle.x - reach, middle.x + reach + 1):
			if problem(Vector2i(x, y)) == "":
				result += 1
	return result


## What shows once the circle is down.
func revealed() -> Array[Rect2i]:
	return Vision.circle_around(center(), _map.recipe.landing_radius)


func footprint_at(cell: Vector2i) -> Rect2i:
	return Rect2i(cell - data.footprint / 2, data.footprint)


## Where the middle of the Town Hall would be, on flat ground.
func center_at(cell: Vector2i) -> Vector3:
	return BuildGrid.cell_to_world_center(footprint_at(cell).position, data.footprint)


func survey(cell: Vector2i) -> Survey:
	var result := Survey.new()
	result.deposits = {Economy.STONE: 0, Economy.TIMBER: 0}
	for at: Vector2i in BuildArea.territory_of(data, center_at(cell)):
		if not has_cell(at):
			continue
		var resource := _map.resource_at(at)
		if resource != "":
			result.deposits[resource] = result.deposits.get(resource, 0) + _map.amount_at(at)
		if not _map.is_closed(at) and _is_reachable(at):
			result.room += 1
	for settlement: Settlement in _map.settlements:
		if settlement.is_revealed:
			var from := Vector2(cell) + Vector2.ONE * 0.5
			var edge := from.clamp(settlement.area.position, settlement.area.end)
			var away := int(from.distance_to(edge))
			result.natives = away if result.natives < 0 else mini(result.natives, away)
	return result


func _is_reachable(cell: Vector2i) -> bool:
	return _map.reachable[cell.y * BuildGrid.GRID_SIZE + cell.x] == 1

