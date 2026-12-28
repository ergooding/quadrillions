## LandingZone — where the Town Hall can land at the start of a run, and what the player would
## have there. MapRecipe has the numbers. LandingScreen shows it.
class_name LandingZone
extends RefCounted


## What there is around a spot.
class Survey:
	## What the deposits in the building area hold, as resource id -> amount.
	var deposits: Dictionary = {}
	## Cells in it that can be built on, also over loose rocks and trees.
	var room: int = 0
	## Cells to the edge of the nearest settlement that the player knows of, or -1 for none.
	var natives: int = -1


var data: BuildingData = null
var _map: MapData = null


func _init(map: MapData, town_hall: BuildingData) -> void:
	_map = map
	data = town_hall


## True if a cell is within the zone. There may still be no room to land on it.
func has_cell(cell: Vector2i) -> bool:
	return (
		_middle_of(cell).distance_to(Vector2.ONE * BuildGrid.GRID_SIZE * 0.5)
		<= _map.recipe.landing_radius
	)


## Why the Town Hall can't land with its middle on a cell, or "".
func problem(cell: Vector2i) -> String:
	if not has_cell(cell):
		return "That is outside the landing zone."
	var around := footprint_at(cell).grow(_map.recipe.landing_room)
	for x: int in range(around.position.x, around.end.x):
		for y: int in range(around.position.y, around.end.y):
			var at := Vector2i(x, y)
			if not BuildGrid.contains(at) or _map.is_closed(at) or not _is_reachable(at):
				return "There is not enough open ground to land."
	return ""


## What shows from orbit where there is fog: the building areas of all spots in the zone.
func seen_from_orbit() -> Array[Rect2i]:
	return Vision.circle_around(
		Vector3.ONE * BuildGrid.GRID_SIZE * 0.5,
		_map.recipe.landing_radius + TerritoryAbility.of(data).radius)


func footprint_at(cell: Vector2i) -> Rect2i:
	return Rect2i(cell - data.footprint / 2, data.footprint)


## Where the middle of the Town Hall would be, on flat ground.
func center_at(cell: Vector2i) -> Vector3:
	return BuildGrid.cell_to_world_center(footprint_at(cell).position, data.footprint)


func survey(cell: Vector2i) -> Survey:
	var result := Survey.new()
	result.deposits = {Economy.STONE: 0, Economy.TIMBER: 0}
	for at: Vector2i in BuildArea.territory_of(data, center_at(cell)):
		var resource := _map.resource_at(at)
		if resource != "":
			result.deposits[resource] = result.deposits.get(resource, 0) + _map.amount_at(at)
		if not _map.is_closed(at) and _is_reachable(at):
			result.room += 1
	for settlement: Settlement in _map.settlements:
		if settlement.is_revealed:
			var middle := _middle_of(cell)
			var edge := middle.clamp(settlement.area.position, settlement.area.end)
			var away := int(middle.distance_to(edge))
			result.natives = away if result.natives < 0 else mini(result.natives, away)
	return result


static func _middle_of(cell: Vector2i) -> Vector2:
	return Vector2(cell) + Vector2.ONE * 0.5


func _is_reachable(cell: Vector2i) -> bool:
	return _map.reachable[cell.y * BuildGrid.GRID_SIZE + cell.x] == 1

