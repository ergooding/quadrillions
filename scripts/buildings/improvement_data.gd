## ImprovementData — something about a building that can be made better on its own, in
## steps, such as the damage of a tower. BuildingData.improvements lists those of a type, and
## Improvements carries them out. `cost` and `needs_tech` are in the steps instead.
class_name ImprovementData
extends EntityData

const NUMERALS: Array[String] = ["", "I", "II", "III", "IV", "V"]

## The first is level 1, or the one after `first_level`.
@export var steps: Array[ImprovementStep] = []

## The level that the player sees on a building without any step. 1 for what every building
## does from the start, such as gathering.
@export var first_level: int = 0

## A building has only one of those that share a slot, and another one takes its place. "" shares
## with none. Their buttons are on a page of their own: see BuildingActions.SLOTS.
@export var slot: String = ""


## Such as "Damage II" after two steps, or only the name if there is a single level.
func level_name(steps_done: int) -> String:
	if shown_levels() == 1:
		return display_name
	return "%s %s" % [display_name, NUMERALS[shown_level(steps_done)]]


## The level that the player sees after some steps.
func shown_level(steps_done: int) -> int:
	return first_level + steps_done


## How many levels the player sees.
func shown_levels() -> int:
	return first_level + steps.size()
