## RunStats — what GameOverScreen tells about a run once it is over: when things happened, and
## who was trained and fell. main.gd owns it and reports to it. Times are seconds of play, in
## which the game wasn't paused.
class_name RunStats
extends RefCounted

const SAVED: Array[StringName] = [&"found", &"destroyed", &"trained", &"lost", &"kills"]

## When the player found a settlement and destroyed it, by its number in MapData.settlements.
var found: Dictionary = {}
var destroyed: Dictionary = {}
var trained: int = 0
var lost: int = 0
## Natives, however they died.
var kills: int = 0


## When the first settlement was found, or -1.0 if none was.
func first_contact() -> float:
	return -1.0 if found.is_empty() else found.values().min()


## The numbers of all settlements: those that were found first come first.
func in_order(count: int) -> Array:
	var result := range(count)
	result.sort_custom(func(a: int, b: int) -> bool:
		var by_a: float = found.get(a, INF)
		var by_b: float = found.get(b, INF)
		return by_a < by_b if by_a != by_b else a < b)
	return result


func save() -> Dictionary:
	return SaveLinks.pick(self, SAVED)


func restore(saved: Dictionary) -> void:
	SaveLinks.put(self, SAVED, saved)
