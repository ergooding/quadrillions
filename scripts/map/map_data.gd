## MapData — what a run starts with, where the deposits are, what the ground is like
## and where enemies come from.
class_name MapData
extends Resource

## Resource id -> amount.
@export var starting_amounts: Dictionary = {}

## Units that stand beside the Town Hall at the start.
@export var starting_units: Array[UnitData] = []

@export var deposits: Array[Deposit] = []

## Where waves can come from.
@export var spawns: Array[SpawnPoint] = []

## Ground that isn't plain. Where patches overlap, the later one counts.
@export var terrain: Array[TerrainPatch] = []


## The spawn point with an id, or null.
func spawn(id: String) -> SpawnPoint:
	for point: SpawnPoint in spawns:
		if point.id == id:
			return point
	push_warning("MapData: there is no spawn point called '%s'" % id)
	return null


## Every deposit cell on the map, as cell -> resource id.
func deposit_cells() -> Dictionary:
	var result: Dictionary = {}
	for deposit: Deposit in deposits:
		for cell: Vector2i in _patch_cells(deposit.center, deposit.cell_count):
			result[cell] = deposit.resource
	return result


## Every cell that isn't plain ground, as cell -> TerrainPatch.
func terrain_cells() -> Dictionary:
	var result: Dictionary = {}
	for patch: TerrainPatch in terrain:
		for cell: Vector2i in _patch_cells(patch.center, patch.cell_count):
			if BuildGrid.contains(cell):
				result[cell] = patch
	return result


## The cells of a patch. The ragged outline is random but the same every time.
func _patch_cells(center: Vector2i, cell_count: int) -> Array[Vector2i]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(center)
	var candidates: Array[Dictionary] = []
	var reach := ceili(sqrt(cell_count)) + 1
	for x: int in range(-reach, reach + 1):
		for y: int in range(-reach, reach + 1):
			var offset := Vector2i(x, y)
			var distance := Vector2(offset).length() + rng.randf_range(0.0, 1.2)
			candidates.append({"cell": center + offset, "distance": distance})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.distance < b.distance)
	var result: Array[Vector2i] = []
	for candidate: Dictionary in candidates.slice(0, cell_count):
		result.append(candidate.cell)
	return result
