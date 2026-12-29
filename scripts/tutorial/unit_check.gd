## UnitCheck — so many living units of a type.
class_name UnitCheck
extends CountCheck

@export var unit: UnitData = null


func count(tutorial: Tutorial) -> int:
	return tutorial.unit_manager.units.filter(
		func(each: PlayerUnit) -> bool: return each.data.id == unit.id).size()


func count_underway(tutorial: Tutorial) -> int:
	var result := 0
	for building: Node3D in tutorial.training.busy_buildings():
		result += tutorial.training.queue_of(building).filter(
			func(each: UnitData) -> bool: return each.id == unit.id).size()
	return result
