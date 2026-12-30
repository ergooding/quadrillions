## NativeBuildingData — resource describing one type of native building. What it does is the sum
## of its abilities, such as a SendAbility. Add a type by creating a .tres in
## res://resources/native_buildings/ and listing it in a Civilization. No code changes needed.
##
## It is an enemy that stands still, so whatever fights enemies can destroy it.
class_name NativeBuildingData
extends EnemyData

@export_group("Settling")
## Every settlement has at least this many of them.
@export var least: int = 0
## How often it is picked for the rest of a settlement, compared with other types.
@export var frequency: float = 1.0


func _can_live() -> bool:
	return false
