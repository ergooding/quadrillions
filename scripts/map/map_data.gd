## MapData — the map of one run: its layers, what is scattered over it and where
## enemies come from. MapGenerator makes it from a MapRecipe and a seed. Only clearing
## things away changes it during the run, through Terrain, which also keeps track of what
## buildings do to the ground.
class_name MapData
extends RefCounted

var recipe: MapRecipe = null
## Whose settlements are on it.
var civilization: Civilization = null
var run_seed: int = 0

## The cell in the middle of the Town Hall: the middle of the map, until it lands elsewhere.
## See Terrain.land_at.
var home: Vector2i = Vector2i.ONE * (BuildGrid.GRID_SIZE / 2)

## Height of every corner of a cell, before anything is built. There is one more
## corner than cells along each side.
var heights: PackedFloat32Array = PackedFloat32Array()

## The kind of ground of every cell, as a place in types.
var kinds: PackedByteArray = PackedByteArray()
var types: Array[TerrainType] = []

## What stands on every cell, as a place in scenery_types, of which the first is null for
## nothing. A map has tens of thousands of cells, so there is no object for each thing.
var scenery: PackedByteArray = PackedByteArray()
var scenery_types: Array[SceneryData] = []
## What is left to gather in every cell, and which deposit it belongs to, or -1.
var amounts: PackedInt32Array = PackedInt32Array()
var deposits: Array[Deposit] = []
var deposit_of: PackedInt32Array = PackedInt32Array()

## 1 for every cell that can be reached from the Town Hall if nothing is built.
var reachable: PackedByteArray = PackedByteArray()

## Where natives live and waves come from, the nearest to the Town Hall first.
var settlements: Array[Settlement] = []
## Where natives live out in the world, who never join a wave.
var territories: Array[Territory] = []


## What was cleared away, as cell -> its place in scenery_types, for the stumps and rubble that
## it leaves.
var cleared: Dictionary = {}

## How deep the water is in every cell, worked out when it is first asked for.
var _depths: PackedFloat32Array = PackedFloat32Array()
## 1 for every cell with water in it or beside it.
var _near_water: PackedByteArray = PackedByteArray()

const SAVED: Array[StringName] = [
	&"run_seed", &"home", &"heights", &"kinds", &"scenery", &"amounts", &"deposit_of",
	&"reachable", &"cleared",
]


## The kind of ground of a cell on the map.
func type_at(cell: Vector2i) -> TerrainType:
	return types[kinds[cell.y * BuildGrid.GRID_SIZE + cell.x]]


## What stands on a cell on the map, or null.
func scenery_at(cell: Vector2i) -> SceneryData:
	return scenery_types[scenery[cell.y * BuildGrid.GRID_SIZE + cell.x]]


## True if what stands on a cell on the map lets nobody pass.
func is_blocked(cell: Vector2i) -> bool:
	var thing := scenery_at(cell)
	return thing != null and BlockAbility.of(thing) != null


## True if nobody can cross a cell on the map, because of the ground or what stands on it.
func is_closed(cell: Vector2i) -> bool:
	return type_at(cell).is_closed or is_blocked(cell)


## How high the ground rises over a cell and those around it, by nature: for a cliff, how high
## it is.
func drop_at(cell: Vector2i) -> float:
	var corners := BuildGrid.GRID_SIZE + 1
	var lowest := INF
	var highest := -INF
	for y: int in range(maxi(cell.y - 1, 0), mini(cell.y + 3, corners)):
		for x: int in range(maxi(cell.x - 1, 0), mini(cell.x + 3, corners)):
			lowest = minf(lowest, heights[y * corners + x])
			highest = maxf(highest, heights[y * corners + x])
	return highest - lowest


## How deep the water is in a cell, in world units, or 0 on land. It gets one deeper with every
## cell from the shore.
func depth_at(cell: Vector2i) -> float:
	if _depths.is_empty():
		_measure_water()
	return _depths[cell.y * BuildGrid.GRID_SIZE + cell.x]


## The same at any spot, even between the middles of cells.
func depth_near(at: Vector3) -> float:
	# Every unit asks for every picture, and most are nowhere near water.
	if _depths.is_empty():
		_measure_water()
	var here := BuildGrid.world_to_cell(at)
	if not BuildGrid.contains(here) or _near_water[here.y * BuildGrid.GRID_SIZE + here.x] == 0:
		return 0.0
	var spot := Vector2(at.x, at.z) - Vector2.ONE * 0.5
	var first := Vector2i(spot.floor())
	var share := spot - Vector2(first)
	var last := Vector2i.ONE * (BuildGrid.GRID_SIZE - 1)
	var of := func(x: int, y: int) -> float:
		return depth_at((first + Vector2i(x, y)).clamp(Vector2i.ZERO, last))
	return lerpf(
		lerpf(of.call(0, 0), of.call(1, 0), share.x),
		lerpf(of.call(0, 1), of.call(1, 1), share.x), share.y)


func _measure_water() -> void:
	var water := water_cells()
	_depths = distances(water, 0)
	var to_water := distances(water, 1)
	_near_water.resize(water.size())
	for i: int in range(water.size()):
		_near_water[i] = 1 if to_water[i] < 1.5 else 0


## 1 for every cell under water, and 0 for the others.
func water_cells() -> PackedByteArray:
	var result := PackedByteArray()
	result.resize(kinds.size())
	for i: int in range(kinds.size()):
		result[i] = 1 if types[kinds[i]].material.is_liquid else 0
	return result


## For every cell, about how far the nearest one with a value is.
static func distances(cells: PackedByteArray, value: int) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	result.resize(cells.size())
	for i: int in range(cells.size()):
		result[i] = 0.0 if cells[i] == value else 99.0
	# There and back again. Each pass looks at the neighbors it has already been to.
	for back: bool in [false, true]:
		var way := -1 if back else 1
		for step: int in range(cells.size()):
			var i := cells.size() - 1 - step if back else step
			var x := i % BuildGrid.GRID_SIZE
			var behind := x - way
			var has_behind := behind >= 0 and behind < BuildGrid.GRID_SIZE
			var above := i - way * BuildGrid.GRID_SIZE
			if has_behind:
				result[i] = minf(result[i], result[i - way] + 1.0)
			if above >= 0 and above < cells.size():
				result[i] = minf(result[i], result[above] + 1.0)
				if has_behind:
					result[i] = minf(result[i], result[above - way] + 1.414)
				if x + way >= 0 and x + way < BuildGrid.GRID_SIZE:
					result[i] = minf(result[i], result[above + way] + 1.414)
	return result


## True for each cell that nobody can cross, as 1 or 0.
func closed_cells() -> PackedByteArray:
	var blocks := scenery_types.map(func(thing: SceneryData) -> bool:
		return thing != null and BlockAbility.of(thing) != null)
	var result := PackedByteArray()
	result.resize(kinds.size())
	for i: int in range(kinds.size()):
		result[i] = 1 if types[kinds[i]].is_closed or blocks[scenery[i]] else 0
	return result


## The resource that can be collected from a cell, or "". Also off the map.
func resource_at(cell: Vector2i) -> String:
	if not BuildGrid.contains(cell):
		return ""
	var thing := scenery_at(cell)
	var deposit := DepositAbility.of(thing) if thing != null else null
	return deposit.resource if deposit != null else ""


## What is left to gather in a cell on the map.
func amount_at(cell: Vector2i) -> int:
	return amounts[cell.y * BuildGrid.GRID_SIZE + cell.x]


## The deposit that a cell belongs to, or null if there is nothing left in it.
func deposit_at(cell: Vector2i) -> Deposit:
	if not BuildGrid.contains(cell) or amount_at(cell) == 0:
		return null
	return deposits[deposit_of[cell.y * BuildGrid.GRID_SIZE + cell.x]]


## Take as much as there is from a cell, up to a most. Returns how much that was. Whoever calls
## it clears the cell once it is empty; see Terrain.
func take(cell: Vector2i, most: int) -> int:
	var deposit := deposit_at(cell)
	if deposit == null:
		return 0
	var taken := mini(most, amount_at(cell))
	amounts[cell.y * BuildGrid.GRID_SIZE + cell.x] -= taken
	deposit.amount -= taken
	return taken


## What a cell on the map is made of: what stands there, or else the ground.
func material_at(cell: Vector2i) -> Substance:
	var thing := scenery_at(cell)
	return thing.made_of() if thing != null else type_at(cell).material


## The tint of the ground of a cell on the map, as the player sees it.
func color_at(cell: Vector2i) -> Color:
	var thing := shown_scenery_at(cell)
	return thing.ground_color if thing != null and thing.covers_ground() else type_at(cell).color


## True if natives live on a cell and the player knows it.
func is_known_settled(cell: Vector2i) -> bool:
	return settlements.any(func(settlement: Settlement) -> bool:
		return (
			settlement.is_revealed and not settlement.is_destroyed
			and settlement.area.has_point(cell)))


## True if natives live on a cell, also where the player doesn't know it.
func is_settled(cell: Vector2i) -> bool:
	return settlements.any(func(settlement: Settlement) -> bool:
		return not settlement.is_destroyed and settlement.area.has_point(cell))


## What the player sees on a cell on the map, or null. It differs from scenery_at where natives
## live that weren't found yet.
func shown_scenery_at(cell: Vector2i) -> SceneryData:
	for settlement: Settlement in settlements:
		if not settlement.is_revealed and settlement.cover.has(cell):
			return scenery_types[settlement.cover[cell]]
	return scenery_at(cell)


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

## All of it, rather than only the seed. So a saved game keeps its map when a later version of
## the game makes others.
func save() -> Dictionary:
	var result := SaveLinks.pick(self, SAVED)
	result.merge({
		"size": BuildGrid.GRID_SIZE,
		"recipe": SaveLinks.path_of(recipe), "civilization": SaveLinks.path_of(civilization),
		"types": SaveLinks.paths_of(types), "scenery_types": SaveLinks.paths_of(scenery_types),
		"deposits": deposits.map(func(deposit: Deposit) -> Dictionary:
			return SaveLinks.pick(deposit, Deposit.SAVED)),
		"settlements": settlements.map(
			func(settlement: Settlement) -> Dictionary: return settlement.save()),
		"territories": territories.map(
			func(territory: Territory) -> Dictionary: return territory.save()),
	})
	return result


static func restored(saved: Dictionary) -> MapData:
	var result := MapData.new()
	SaveLinks.put(result, SAVED, saved)
	result.recipe = SaveLinks.data_at(saved["recipe"]) as MapRecipe
	result.civilization = SaveLinks.data_at(saved["civilization"]) as Civilization
	result.types.assign(SaveLinks.all_at(saved["types"]))
	result.scenery_types.assign(SaveLinks.all_at(saved["scenery_types"]))
	for row: Dictionary in saved["deposits"]:
		var deposit := Deposit.new()
		SaveLinks.put(deposit, Deposit.SAVED, row)
		result.deposits.append(deposit)
	for row: Dictionary in saved["settlements"]:
		result.settlements.append(Settlement.restored(row))
	for row: Dictionary in saved["territories"]:
		result.territories.append(Territory.restored(row))
	return result


## A number for a territory, for a native to say where it lives: those out in the world count from
## 0 up, those of the settlements from -2 down, and -1 is none.
func number_of_territory(territory: Territory) -> int:
	if territory == null:
		return SaveLinks.NONE
	for i: int in range(settlements.size()):
		if settlements[i].territory() == territory:
			return -2 - i
	return territories.find(territory)


func territory_with(number: int) -> Territory:
	if number == SaveLinks.NONE:
		return null
	return territories[number] if number >= 0 else settlements[-2 - number].territory()
