## Territory — a part of the map where natives live who never join a wave. They attack whatever
## the player has in it, chase who gets away, and come back. MapGenerator places those out in the world, and
## every settlement has one for its guards. Territories moves the natives.
class_name Territory
extends RefCounted

var center: Vector3 = Vector3.ZERO
## In cells.
var radius: float = 8.0
## Who lives there at the start, or null for the guards of a settlement.
var group: WildlifeGroup = null
## Everybody who belongs there. Some may be dead.
var natives: Array[HordeUnit] = []
## True once the player has seen a part of it. Only then it is outlined.
var is_known: bool = true


func has_spot(at: Vector3) -> bool:
	return at.distance_to(center) <= radius


## Have everybody there go after the player.
func provoke() -> void:
	for unit: HordeUnit in natives:
		unit.chase_left = unit.data.pursuit_time


func alive() -> Array[HordeUnit]:
	return natives.filter(func(unit: HordeUnit) -> bool:
		return unit.state != HordeUnit.State.DEAD)
