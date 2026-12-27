## FlowLayout — which cells buildings stand on and the height of the ground, as a
## FlowField needs them. It can also describe buildings that are only planned.
class_name FlowLayout
extends RefCounted

## How much longer a way around may be, in cells of plain ground, to save breaking
## through one point of health. Only matters where every way is closed.
const COST_PER_HEALTH: float = 0.25

## Per cell: 0 if free, or else what it costs to break through.
var walls: PackedFloat32Array = PackedFloat32Array()
## Per cell: 1 if it or a cell beside it has a building. Bodies in the others needn't look
## out for any.
var tight: PackedByteArray = PackedByteArray()
## The cells everything flows to.
var goal: PackedInt32Array = PackedInt32Array()
## The height of the ground at every corner of a cell; see Terrain.
var corners: PackedFloat32Array = PackedFloat32Array()


## The buildings that stand now, without some of them, and with planned ones.
static func create(left_out: Array[Node3D] = [], planned: Array[PlannedBuilding] = []) -> FlowLayout:
	var result := FlowLayout.new()
	result.walls.resize(BuildGrid.GRID_SIZE * BuildGrid.GRID_SIZE)
	result.tight.resize(result.walls.size())
	var town_hall := BuildGrid.get_unique("town_hall")
	for cell: Vector2i in BuildGrid.occupied_cells():
		var building := BuildGrid.get_building(cell)
		if building not in left_out:
			result._add_cell(cell, building.get_meta("building_data"), building == town_hall)
	var added: Array[Rect2i] = []
	for plan: PlannedBuilding in planned:
		added.append(plan.footprint())
		for x: int in range(plan.data.footprint.x):
			for y: int in range(plan.data.footprint.y):
				result._add_cell(plan.cell + Vector2i(x, y), plan.data, false)
	var removed: Array[Rect2i] = []
	for building: Node3D in left_out:
		if not BuildGrid.is_walking(building):
			removed.append(BuildGrid.footprint_of(building))
	result.corners = Terrain.heights_with(added, removed)
	return result


## Uses full health, not what is left of it, so that the way through a closed base
## doesn't change while it is being attacked.
func _add_cell(cell: Vector2i, data: BuildingData, is_goal: bool) -> void:
	var i := cell.y * BuildGrid.GRID_SIZE + cell.x
	var depth := mini(data.footprint.x, data.footprint.y)
	walls[i] = 1.0 + data.max_health * COST_PER_HEALTH / depth
	for x: int in range(maxi(cell.x - 1, 0), mini(cell.x + 2, BuildGrid.GRID_SIZE)):
		for y: int in range(maxi(cell.y - 1, 0), mini(cell.y + 2, BuildGrid.GRID_SIZE)):
			tight[y * BuildGrid.GRID_SIZE + x] = 1
	if is_goal:
		goal.append(i)
