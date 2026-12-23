## FlowLayout — which cells buildings stand on, as a FlowField needs it. It can also
## describe buildings that are only planned.
class_name FlowLayout
extends RefCounted

## How much longer a way around may be, in cells of plain ground, to save breaking
## through one point of health. Only matters where every way is closed.
const COST_PER_HEALTH: float = 0.25

## Per cell: 0 if free, or else what it costs to break through.
var walls: PackedFloat32Array = PackedFloat32Array()
## The cells everything flows to.
var goal: PackedInt32Array = PackedInt32Array()


func _init() -> void:
	walls.resize(BuildGrid.GRID_SIZE * BuildGrid.GRID_SIZE)


## The buildings that stand now, without some of them.
static func standing(left_out: Array[Node3D] = []) -> FlowLayout:
	var result := FlowLayout.new()
	var town_hall := BuildGrid.get_unique("town_hall")
	for cell: Vector2i in BuildGrid.occupied_cells():
		var building := BuildGrid.get_building(cell)
		if building not in left_out:
			result._add_cell(cell, building.get_meta("building_data"), building == town_hall)
	return result


func add_planned(planned: PlannedBuilding) -> void:
	for x: int in range(planned.data.footprint.x):
		for y: int in range(planned.data.footprint.y):
			_add_cell(planned.cell + Vector2i(x, y), planned.data, false)


## Uses full health, not what is left of it, so that the way through a closed base
## doesn't change while it is being attacked.
func _add_cell(cell: Vector2i, data: BuildingData, is_goal: bool) -> void:
	var i := cell.y * BuildGrid.GRID_SIZE + cell.x
	var depth := mini(data.footprint.x, data.footprint.y)
	walls[i] = 1.0 + data.max_health * COST_PER_HEALTH / depth
	if is_goal:
		goal.append(i)
