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


## Everything it gives and takes, apart from its cost.
func effects() -> Array[EffectLine]:
	var result: Array[EffectLine] = []
	for type: String in yields:
		result.append(EffectLine.new(
			"%+d %s" % [yields[type], Economy.display_name(type).to_lower()], yields[type] > 0
		))
	if not units.is_empty():
		result.append(EffectLine.new("%d x %s" % [units.size(), units[0].display_name], true))
	for bonus: StatBonus in bonuses:
		result.append(EffectLine.new(
			bonus.describe() + ("" if is_policy else " for %d seconds" % int(duration)),
			bonus.is_gain()
		))
	if population() > 0:
		result.append(EffectLine.new("takes up %d supplies" % population(), false))
	return EffectLine.gains_first(result)


## Supplies that its units need.
func population() -> int:
	var result := 0
	for unit: UnitData in units:
		result += unit.population
	return result


## What it does, in words.
func effect_text() -> String:
	return EffectLine.describe_all(effects())
