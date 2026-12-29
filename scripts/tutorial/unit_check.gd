## UnitCheck — so many living units of a type.
class_name UnitCheck
extends CountCheck

@export var unit: UnitData = null


func count(tutorial: Tutorial) -> int:
	return tutorial.unit_manager.units.filter(
		func(each: PlayerUnit) -> bool: return each.data.id == unit.id).size()
