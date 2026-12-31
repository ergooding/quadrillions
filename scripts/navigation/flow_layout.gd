## FlowLayout — which cells buildings stand on and the height of the ground, as a
## FlowField needs them. Units that close the way count like buildings. It can also
## describe what is only planned.
class_name FlowLayout
extends RefCounted

## How much longer a way around may be, in cells of plain ground, to save breaking
## through one point of health. Only matters where every way is closed.
const COST_PER_HEALTH: float = 0.0625

## Per cell: 0 if free, or else what it costs to break through.
var walls: PackedFloat32Array = PackedFloat32Array()
## Per cell: 1 if it or a cell beside it has a building. Bodies in the others needn't look
## out for any.
var tight: PackedByteArray = PackedByteArray()
## The cells everything flows to.
var goal: PackedInt32Array = PackedInt32Array()
## The cells of other buildings that enemies go for, and how high above the goal each lies: see
## BuildingData.target_distance.
var targets: Dictionary = {}
## The height of the ground at every corner of a cell; see Terrain.
var corners: PackedFloat32Array = PackedFloat32Array()


## The buildings that stand now, without some of them, and with planned ones. stands are the
## cells that units close, as PlayerUnit -> Array[Vector2i]. Those of units that dig in, or are
## planned to as the keys of digging, are targets as well. lowered are the buildings that are let
## into the ground, as the keys.
static func create(
		left_out: Array[Node3D] = [], planned: Array[PlannedBuilding] = [],
		stands: Dictionary = BuildGrid.stands(), digging: Dictionary = {},
		lowered: Dictionary = BuildGrid.lowered_buildings()) -> FlowLayout:
	var result := FlowLayout.new()
	result.walls.resize(BuildGrid.GRID_SIZE * BuildGrid.GRID_SIZE)
	result.tight.resize(result.walls.size())
	var town_hall := BuildGrid.get_unique("town_hall")
	var types: Dictionary = {}   # cell -> BuildingData
	var areas: Dictionary = {}   # cell -> all cells of the same building, for planned ones
	for cell: Vector2i in BuildGrid.occupied_cells():
		var building := BuildGrid.get_building(cell)
		if building not in left_out:
			types[cell] = building.get_meta("building_data")
			# A tower beside a lowered wall is still a part of the maze, so that wall is in types.
			if not lowered.has(building):
				result._add_cell(cell, types[cell], building == town_hall)
	var added: Array[Rect2i] = []
	for plan: PlannedBuilding in planned:
		added.append(plan.footprint())
		for x: int in range(plan.footprint().size.x):
			for y: int in range(plan.footprint().size.y):
				var cell := plan.cell + Vector2i(x, y)
				types[cell] = plan.data
				areas[cell] = plan.footprint()
				result._add_cell(cell, plan.data, false)
	result._join_up(types, areas, lowered)
	for cell: Vector2i in _parts_of_walls(types):
		result.targets.erase(cell.y * BuildGrid.GRID_SIZE + cell.x)
	for unit: PlayerUnit in stands:
		var digs_in := unit.camp != null or digging.has(unit)
		for cell: Vector2i in stands[unit]:
			var i := cell.y * BuildGrid.GRID_SIZE + cell.x
			if result.walls[i] != 0.0:
				continue
			result._close(cell, unit.toughness(digs_in))
			if digs_in:
				result.targets[i] = unit.dig_in.target_distance
	var removed: Array[Rect2i] = []
	for building: Node3D in left_out:
		if not BuildGrid.is_walking(building):
			removed.append(BuildGrid.footprint_of(building))
	result.corners = Terrain.heights_with(added, removed)
	return result


## Uses full health, not what is left of it, so that the way through a closed base
## doesn't change while it is being attacked.
func _add_cell(cell: Vector2i, data: BuildingData, is_goal: bool) -> void:
	_close(cell, _toughness(data, data.full_health()))
	var i := cell.y * BuildGrid.GRID_SIZE + cell.x
	targets.erase(i)   # something else may be planned there
	if is_goal:
		goal.append(i)
	elif data.lure() >= 0.0:
		targets[i] = data.lure()


## What has to be broken through in each of its cells.
static func _toughness(data: BuildingData, health: float) -> float:
	return health / mini(data.footprint.x, data.footprint.y)


## Neighbors can make a building tougher, and a part of a wall. See Masonry.
func _join_up(types: Dictionary, areas: Dictionary, lowered: Dictionary) -> void:
	var type_at := func(cell: Vector2i) -> BuildingData: return types.get(cell)
	for cell: Vector2i in types:
		var data: BuildingData = types[cell]
		if not Masonry.matters_for(data):
			continue
		var building := BuildGrid.get_building(cell)
		if building != null and lowered.has(building) and not areas.has(cell):
			continue
		var i := cell.y * BuildGrid.GRID_SIZE + cell.x
		var area: Rect2i = areas[cell] if areas.has(cell) else BuildGrid.footprint_of(building)
		_close(cell, _toughness(data, Masonry.full_health(data, area, type_at)))
		if JoinAbility.of(data) != null and Masonry.joined_wall(area, type_at) != null:
			targets.erase(i)


## The cells of what a wall can carry, such as towers, that touch a wall or others that do.
## They count as the wall, or every tower in a maze would draw enemies out of it.
static func _parts_of_walls(types: Dictionary) -> Array[Vector2i]:
	var carried: Dictionary = {}   # BuildingData -> true
	var open: Array[Vector2i] = []
	for cell: Vector2i in types:
		var data: BuildingData = types[cell]
		if not data.can_carry.is_empty():
			open.append(cell)
			for other: BuildingData in data.can_carry:
				carried[other] = true
	var result: Array[Vector2i] = []
	var found: Dictionary = {}
	while not open.is_empty():
		var cell: Vector2i = open.pop_back()
		for x: int in range(-1, 2):
			for y: int in range(-1, 2):
				var next := cell + Vector2i(x, y)
				if types.has(next) and carried.has(types[next]) and not found.has(next):
					found[next] = true
					result.append(next)
					open.append(next)
	return result


## health is how much has to be broken through in this cell.
func _close(cell: Vector2i, health: float) -> void:
	walls[cell.y * BuildGrid.GRID_SIZE + cell.x] = 1.0 + health * COST_PER_HEALTH
	for x: int in range(maxi(cell.x - 1, 0), mini(cell.x + 2, BuildGrid.GRID_SIZE)):
		for y: int in range(maxi(cell.y - 1, 0), mini(cell.y + 2, BuildGrid.GRID_SIZE)):
			tight[y * BuildGrid.GRID_SIZE + x] = 1
