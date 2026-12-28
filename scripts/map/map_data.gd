## MapData — the map of one run: its layers, what is scattered over it and where
## enemies come from. MapGenerator makes it from a MapRecipe and a seed. Only clearing
## things away changes it during the run, through Terrain, which also keeps track of what
## buildings do to the ground.
class_name MapData
extends RefCounted

var recipe: MapRecipe = null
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

## 1 for every cell that can be reached from the Town Hall if nothing is built.
var reachable: PackedByteArray = PackedByteArray()

## Where natives live and waves come from, the nearest to the Town Hall first.
var settlements: Array[Settlement] = []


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


## The same for all cells at once, as 1 or 0.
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


## What a cell on the map is made of: what stands there, or else the ground.
func material_at(cell: Vector2i) -> Substance:
	var thing := scenery_at(cell)
	return thing.material if thing != null else type_at(cell).material


## The tint of the ground of a cell on the map.
func color_at(cell: Vector2i) -> Color:
	var thing := scenery_at(cell)
	return thing.ground_color if thing != null and thing.covers_ground() else type_at(cell).color


## True if natives live on a cell.
func is_settled(cell: Vector2i) -> bool:
	return settlements.any(func(settlement: Settlement) -> bool:
		return settlement.area.has_point(cell))
