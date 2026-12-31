## ImprovementStep — one level of an ImprovementData. The factors say what counts at this
## level, compared with a building without any, so they don't add up with the level before.
class_name ImprovementStep
extends Resource

## What it costs, like EntityData.cost.
@export var cost: Dictionary = {}

## Seconds it takes. The building goes on working meanwhile.
@export var time: float = 5.0

## The technology that must be known first, or null.
@export var needs_tech: TechData = null

## The level of the Town Hall that is needed, or 0.
@export var needs_level: int = 0

@export var damage_factor: float = 1.0
## 1.5 shoots half as often again.
@export var speed_factor: float = 1.0
## Leaves the least reach alone.
@export var reach_factor: float = 1.0

## 2.0 makes those who gather for the building twice as fast at it. They don't walk faster.
@export var gather_factor: float = 1.0

## 2.0 makes the building bring in twice as much by itself, as its IncomeAbility says.
@export var income_factor: float = 1.0

## What its shots are imbued with from now on, or null.
@export var element: Element = null

## Its hits do these types of damage instead, as ArmorAbility.Damage. Empty changes nothing.
@export var types: PackedInt32Array = []


## Why the player can't have it yet, or "".
func problem() -> String:
	var too_low := Progress.level_problem(needs_level)
	return too_low if too_low != "" else Progress.tech_problem(needs_tech)


## Such as "+50% damage". Without types it leaves out what kind of damage that is, and the element.
func describe(with_types: bool = true) -> String:
	var parts := PackedStringArray()
	for change: Array in [
		[damage_factor, "damage"], [speed_factor, "firing speed"], [reach_factor, "range"],
		[gather_factor, "gathering speed"], [income_factor, "income"],
	]:
		if change[0] != 1.0:
			parts.append("%+d%% %s" % [roundi((change[0] - 1.0) * 100.0), change[1]])
	if with_types and element != null:
		parts.append(element.display_name.to_lower())
	if with_types and not types.is_empty():
		parts.append("%s damage" % ArmorAbility.describe(types))
	return ", ".join(parts)
