## DecreeData — resource describing something the government can order through the Town Hall.
## Government carries it out.
##
## A policy stays in force until it is taken back, and there is only room for a few. Any
## other decree happens at once, and may leave its bonuses behind for a while.
class_name DecreeData
extends EntityData

@export var is_policy: bool = false

## The GovernAbility must be of this level.
@export var needs_level: int = 1

## While it is in force.
@export var bonuses: Array[StatBonus] = []

@export_group("At once")
## Resources it brings in, as resource id -> amount.
@export var yields: Dictionary = {}
## Units that report at the Town Hall's flag. They need supplies like any other.
@export var units: Array[UnitData] = []
## Seconds that the bonuses last, if it isn't a policy.
@export var duration: float = 0.0

@export_group("")
## Seconds before it can be issued again.
@export var cooldown: float = 60.0


## What it does, in words.
func effect_text() -> String:
	var parts := PackedStringArray()
	if not yields.is_empty():
		parts.append("Brings in %s." % Economy.describe(yields))
	if not units.is_empty():
		parts.append("Raises %d x %s." % [units.size(), units[0].display_name])
	if not bonuses.is_empty():
		parts.append("%s%s." % [
			StatBonus.describe_all(bonuses),
			"" if is_policy else " for %d seconds" % int(duration)
		])
	return " ".join(parts)
