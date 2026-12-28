## UnitUpgradeData — resource describing one step of a type of unit's upgrade path. UnitData
## lists its path. It is researched like a technology, at the building that trains the unit, and
## then counts for every unit of the type, also for those that are out there already.
class_name UnitUpgradeData
extends TechData

## The id of the type of unit.
@export var unit: String = ""
## Its place in the path, from 1. The model of the unit shows what is added: see PoseModel.
@export var level: int = 1
## What it adds to the model, by its name there: "1" for "graft1_walk_00" and so on.
@export var graft: String = "1"

@export var health_factor: float = 1.0
@export var changes: Array[AbilityChange] = []
## Parts that the unit gets. One that it has already is replaced.
@export var adds: Array[Ability] = []
## What its hits do from now on besides damage, or null for what they did before.
@export var on_hit: HitEffect = null
## How it gets around from now on, or null for the same as before.
@export var travel: Travel = null


## Such as "2: Keen Eyes". Both choices of a step have the same number.
func level_name() -> String:
	return "%d: %s" % [level, display_name]


## The technologies that it needs, upgrades left out, or "".
func tech_names() -> String:
	var names := PackedStringArray()
	for tech: TechData in requires:
		if tech is not UnitUpgradeData:
			names.append(tech.display_name)
	return " and ".join(names)


## True if only one of this and another one can be made: they are the same step.
func is_instead_of(other: TechData) -> bool:
	var upgrade := other as UnitUpgradeData
	return upgrade != null and upgrade != self and upgrade.unit == unit and upgrade.level == level


## True if the player has made the other choice.
func is_ruled_out() -> bool:
	return Progress.upgrades_of(unit).any(is_instead_of)


## What it changes in numbers, such as "+30% damage", or "".
func effect_text() -> String:
	var parts := PackedStringArray()
	if health_factor != 1.0:
		parts.append("%s health" % StatBonus.percent(health_factor))
	for change: AbilityChange in changes:
		if change.describe() != "":
			parts.append(change.describe())
	return ", ".join(parts)


## The parts of a unit after this upgrade. The ones that change are copies.
func improve(parts: Array[Ability]) -> Array[Ability]:
	var result: Array[Ability] = []
	for ability: Ability in parts:
		var is_replaced := adds.any(func(added: Ability) -> bool:
			return added.get_script() == ability.get_script())
		if is_replaced:
			continue
		var wanted := changes.filter(func(change: AbilityChange) -> bool: return change.fits(ability))
		var is_new_attack := on_hit != null and ability is AttackAbility
		var is_new_move := travel != null and ability is MoveAbility
		var changed: Ability = ability
		if not wanted.is_empty() or is_new_attack or is_new_move:
			changed = ability.duplicate()
		if is_new_attack:
			(changed as AttackAbility).on_hit = on_hit
		if is_new_move:
			(changed as MoveAbility).travel = travel
		for change: AbilityChange in wanted:
			change.apply(changed)
		result.append(changed)
	result.append_array(adds)
	return result
