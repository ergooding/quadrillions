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

@export var damage_factor: float = 1.0
## 1.5 shoots half as often again.
@export var speed_factor: float = 1.0
## Leaves the least reach alone.
@export var reach_factor: float = 1.0

## Chance that a hit starts a fire, if that is more than the attack has by itself.
@export var ignites: float = 0.0

## Its hits do these types of damage instead, as ArmorAbility.Damage. Empty changes nothing.
@export var types: PackedInt32Array = []


## Such as "+50% damage".
func describe() -> String:
	var parts := PackedStringArray()
	for change: Array in [[damage_factor, "damage"], [speed_factor, "firing speed"], [reach_factor, "range"]]:
		if change[0] != 1.0:
			parts.append("%+d%% %s" % [roundi((change[0] - 1.0) * 100.0), change[1]])
	if ignites > 0.0:
		parts.append("sets fire to forests")
	if not types.is_empty():
		parts.append("%s damage" % ArmorAbility.describe(types))
	return ", ".join(parts)
