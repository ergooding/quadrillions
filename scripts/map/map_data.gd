## MapData — the map of one run: its layers, where the deposits are and where enemies
## come from. MapGenerator makes it from a MapRecipe and a seed. It never changes
## during the run; Terrain keeps track of what buildings do to the ground.
class_name MapData
extends RefCounted

var recipe: MapRecipe = null
var run_seed: int = 0

## Height of every corner of a cell, before anything is built. There is one more
## corner than cells along each side.
var heights: PackedFloat32Array = PackedFloat32Array()

## The kind of ground of every cell, as a place in types.
var kinds: PackedByteArray = PackedByteArray()
var types: Array[TerrainType] = []

## 1 for every cell that can be reached from the Town Hall while nothing is built.
var reachable: PackedByteArray = PackedByteArray()

## Every deposit cell, as cell -> resource id.
var deposits: Dictionary = {}

## Where natives live and waves come from, the nearest to the Town Hall first.
var settlements: Array[Settlement] = []


## The kind of ground of a cell on the map.
func type_at(cell: Vector2i) -> TerrainType:
	return types[kinds[cell.y * BuildGrid.GRID_SIZE + cell.x]]


## True if natives live on a cell.
func is_settled(cell: Vector2i) -> bool:
	return settlements.any(func(settlement: Settlement) -> bool:
		return settlement.area.has_point(cell))
