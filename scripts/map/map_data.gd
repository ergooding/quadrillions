## MapData — what a run starts with and where the deposits are.
class_name MapData
extends Resource

## Resource id -> amount.
@export var starting_amounts: Dictionary = {}

## Units that stand beside the Town Hall at the start.
@export var starting_units: Array[UnitData] = []

@export var deposits: Array[Deposit] = []


## Every deposit cell on the map, as cell -> resource id. The ragged outline is
## random but the same every time.
func deposit_cells() -> Dictionary:
	var result: Dictionary = {}
	var rng := RandomNumberGenerator.new()
	for deposit: Deposit in deposits:
		rng.seed = hash(deposit.center)
		var candidates: Array[Dictionary] = []
		var reach := ceili(sqrt(deposit.cell_count)) + 1
		for x: int in range(-reach, reach + 1):
			for y: int in range(-reach, reach + 1):
				var offset := Vector2i(x, y)
				var distance := Vector2(offset).length() + rng.randf_range(0.0, 1.2)
				candidates.append({"cell": deposit.center + offset, "distance": distance})
		candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return a.distance < b.distance)
		for candidate: Dictionary in candidates.slice(0, deposit.cell_count):
			result[candidate.cell] = deposit.resource
	return result
