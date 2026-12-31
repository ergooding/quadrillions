## ImprovementCheck — so many buildings of a type that were upgraded in any way, such as a
## tower with more damage.
class_name ImprovementCheck
extends CountCheck

@export var building: BuildingData = null


func count(_tutorial: Tutorial) -> int:
	return _those_with(func(node: Node3D) -> bool: return not Improvements.levels_of(node).is_empty())


func count_underway(tutorial: Tutorial) -> int:
	return _those_with(func(node: Node3D) -> bool:
		return (
			Improvements.levels_of(node).is_empty()
			and not tutorial.improvements.jobs_of(node).is_empty()))


func _those_with(fits: Callable) -> int:
	return BuildGrid.standing_buildings().filter(func(node: Node3D) -> bool:
		return (
			(node.get_meta("building_data") as BuildingData).id == building.id
			and fits.call(node))).size()
