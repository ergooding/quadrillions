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

## Where waves can come from.
var spawns: Array[SpawnPoint] = []


## The kind of ground of a cell on the map.
func type_at(cell: Vector2i) -> TerrainType:
	return types[kinds[cell.y * BuildGrid.GRID_SIZE + cell.x]]


## The spawn point with an id, or null.
func spawn(id: String) -> SpawnPoint:
	for point: SpawnPoint in spawns:
		if point.id == id:
			return point
	push_warning("MapData: there is no spawn point called '%s'" % id)
	return null
