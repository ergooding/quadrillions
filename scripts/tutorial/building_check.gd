## BuildingCheck — so many finished buildings of a type, at any level.
class_name BuildingCheck
extends CountCheck

@export var building: BuildingData = null


func count(_tutorial: Tutorial) -> int:
	return BuildGrid.standing_buildings().filter(func(node: Node3D) -> bool:
		return (
			(node.get_meta("building_data") as BuildingData).id == building.id
			and not BuildGrid.is_site(node))).size()


func count_underway(_tutorial: Tutorial) -> int:
	return BuildGrid.sites().keys().filter(func(node: Node3D) -> bool:
		return (node.get_meta("building_data") as BuildingData).id == building.id).size()
