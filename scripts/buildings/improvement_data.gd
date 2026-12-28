## ImprovementData — something about a building that can be made better on its own, in
## steps, such as the damage of a tower. BuildingData.improvements lists those of a type, and
## Improvements carries them out. `cost` and `needs_tech` are in the steps instead.
class_name ImprovementData
extends EntityData

const NUMERALS: Array[String] = ["", "I", "II", "III", "IV", "V"]

## The first is level 1.
@export var steps: Array[ImprovementStep] = []


## Such as "Damage II", or only the name if there is a single level.
func level_name(level: int) -> String:
	return display_name if steps.size() == 1 else "%s %s" % [display_name, NUMERALS[level]]
