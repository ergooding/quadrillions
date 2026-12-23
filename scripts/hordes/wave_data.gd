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

## How many native settlements it comes from, the nearest first. Each unit picks one
## of them at random. If the map has fewer, it comes from all of them.
@export var settlements: int = 1


## Total number of units in the wave.
func total_count() -> int:
	var total: int = 0
	for entry: WaveEntry in entries:
		total += entry.count
	return total


## The enemy types in the wave, each once.
func enemy_types() -> Array[EnemyData]:
	var result: Array[EnemyData] = []
	for entry: WaveEntry in entries:
		if entry.enemy not in result:
			result.append(entry.enemy)
	return result
