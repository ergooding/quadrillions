## DestroyGoal — destroy settlements of the natives, with every building in them.
class_name DestroyGoal
extends MissionGoal

## How many. 0 for all of them.
@export var settlements: int = 0


func is_done(mission: Mission) -> bool:
	if settlements == 0:
		return mission.horde_manager.native_buildings.standing.is_empty()
	return _destroyed(mission) >= _needed(mission)


## How many settlements there are is no secret, only where they are.
func status(mission: Mission) -> String:
	var left := 0
	for settlement: Settlement in mission.horde_manager.map.settlements:
		if settlement.is_revealed and not settlement.is_destroyed:
			left += settlement.buildings.size()
	var result := "%s destroyed: %d/%d" % [
		"All settlements" if settlements == 0 else "Settlements",
		mini(_destroyed(mission), _needed(mission)), _needed(mission)
	]
	return result + (" (%d buildings left of those found)" % left if left > 0 else "")


func brief(_shipping: float = 1.0) -> String:
	if settlements == 0:
		return "Find every settlement of the locals and destroy all of its buildings."
	return "Find %s of the locals and destroy %s." % [
		"a settlement" if settlements == 1 else "%d settlements" % settlements,
		"all of its buildings" if settlements == 1 else "all of their buildings"
	]


## A map may have fewer than are asked for.
func _needed(mission: Mission) -> int:
	var there := mission.horde_manager.map.settlements.size()
	return there if settlements == 0 else mini(settlements, there)


static func _destroyed(mission: Mission) -> int:
	return mission.horde_manager.map.settlements.filter(
		func(settlement: Settlement) -> bool: return settlement.is_destroyed).size()
