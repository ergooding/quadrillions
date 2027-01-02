## WaveData — one wave. WavePlan makes them.
class_name WaveData
extends Resource

## Seconds to wait before this wave, counted from the end of the previous
## wave's spawning (or from game start for the first wave).
@export var delay_before: float = 45.0

## Units spawned per second.
@export var spawn_rate: float = 3.5

## Enemy types in this wave, each once. Mixed types spawn in random order.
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


## How strong it is, in Gun Towers.
func strength() -> float:
	var total: float = 0.0
	for entry: WaveEntry in entries:
		total += entry.count * entry.enemy.worth
	return total


## How crowded the wave makes a gap, see EnemyData.room_taken.
func room_taken() -> float:
	var total: float = 0.0
	for entry: WaveEntry in entries:
		total += entry.count * entry.enemy.room_taken()
	return total


## The enemy types in the wave, each once.
func enemy_types() -> Array[EnemyData]:
	var result: Array[EnemyData] = []
	for entry: WaveEntry in entries:
		if entry.enemy not in result:
			result.append(entry.enemy)
	return result


## What is in it, such as "20 x Archer, 5 x Knight".
func describe() -> String:
	var parts := PackedStringArray()
	for entry: WaveEntry in entries:
		parts.append("%d x %s" % [entry.count, entry.enemy.display_name])
	parts.reverse()
	return ", ".join(parts)


func save() -> Dictionary:
	return {
		"delay_before": delay_before, "spawn_rate": spawn_rate, "settlements": settlements,
		"entries": entries.map(func(entry: WaveEntry) -> Array:
			return [SaveLinks.path_of(entry.enemy), entry.count]),
	}


static func restored(saved: Dictionary) -> WaveData:
	var result := WaveData.new()
	result.delay_before = saved["delay_before"]
	result.spawn_rate = saved["spawn_rate"]
	result.settlements = saved["settlements"]
	for row: Array in saved["entries"]:
		var entry := WaveEntry.new()
		entry.enemy = SaveLinks.data_at(row[0]) as EnemyData
		entry.count = row[1]
		result.entries.append(entry)
	return result
