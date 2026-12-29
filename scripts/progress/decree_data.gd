## DecreeData — resource describing something the government can order through the Town Hall.
## Government carries it out.
##
## A policy stays in force until it is taken back, and there is only room for a few. What it
## gives grows in steps while it is in force, and what it takes stays the same. Any
## other decree happens at once, and may leave its bonuses behind for a while.
class_name DecreeData
extends EntityData

@export var is_policy: bool = false

## The GovernAbility must be of this level.
@export var needs_level: int = 1

## While it is in force. For a policy, this is its first step; see bonuses_at.
@export var bonuses: Array[StatBonus] = []

@export_group("Growth of a policy")
## Seconds in force from one step to the next.
@export var step_time: float = 180.0
@export var most_steps: int = 5
## What each further step adds, as a share of what the first one gives.
@export var step_share: float = 0.5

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


## The step after so many seconds in force. The first is 1.
func step_after(seconds: float) -> int:
	return clampi(1 + int(seconds / step_time), 1, most_steps) if is_policy else 1


## Its bonuses at a step.
func bonuses_at(step: int) -> Array[StatBonus]:
	return StatBonus.deepen_all(bonuses, 1.0 + step_share * (step - 1))


## Everything it gives and takes, apart from its cost, at a step and with what it can grow to.
func effects(step: int = 1) -> Array[EffectLine]:
	var result: Array[EffectLine] = []
	for type: String in yields:
		result.append(EffectLine.new(
			"%+d %s" % [yields[type], Economy.display_name(type).to_lower()], yields[type] > 0
		))
	if not units.is_empty():
		result.append(EffectLine.new("%d x %s" % [units.size(), units[0].display_name], true))
	var now := bonuses_at(step)
	var at_most := bonuses_at(most_steps if is_policy else 1)
	for i: int in range(now.size()):
		result.append(EffectLine.new(
			now[i].describe(at_most[i].factor)
			+ ("" if is_policy else " for %d seconds" % int(duration)),
			now[i].is_gain()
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
func effect_text(step: int = 1) -> String:
	return EffectLine.describe_all(effects(step))
