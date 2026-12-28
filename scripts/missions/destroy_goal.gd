## DestroyGoal — destroy every building of the natives.
class_name DestroyGoal
extends MissionGoal


func is_done(mission: Mission) -> bool:
	return mission.horde_manager.native_buildings.standing.is_empty()


## How many settlements there are is no secret, only where they are.
func status(mission: Mission) -> String:
	var settlements := mission.horde_manager.map.settlements
	var gone := 0
	var left := 0
	for settlement: Settlement in settlements:
		if settlement.is_destroyed:
			gone += 1
		elif settlement.is_revealed:
			left += settlement.buildings.size()
	var result := "Settlements destroyed: %d/%d" % [gone, settlements.size()]
	return result + (" (%d buildings left of those found)" % left if left > 0 else "")


func brief() -> String:
	return "Find every settlement of the natives and destroy all of its buildings."
