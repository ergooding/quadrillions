## WaveData — resource describing one wave.
class_name WaveData
extends Resource

## Seconds to wait before this wave, counted from the end of the previous
## wave's spawning (or from game start for the first wave).
@export var delay_before: float = 45.0

## Units spawned per second.
@export var spawn_rate: float = 3.5

## Enemy types in this wave. Mixed types spawn in random order.
@export var entries: Array[WaveEntry] = []

## Grid cells units appear around. Each unit picks one at random.
@export var spawn_cells: Array[Vector2i] = [Vector2i(32, 2)]


## Total number of units in the wave.
func total_count() -> int:
	var total: int = 0
	for entry: WaveEntry in entries:
		total += entry.count
	return total
