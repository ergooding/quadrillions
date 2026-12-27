## Government — carries out decrees for the buildings with a GovernAbility, which is the Town
## Hall. Created by main.gd and added as a scene child (NOT an autoload). Decrees can be
## issued while the game is paused; what they give comes at once.
class_name Government
extends Node

# Injected by main.gd before add_child.
var unit_manager: UnitManager = null
var training: Training = null

var _policies: Array[DecreeData] = []   # in force, the oldest first
var _lasting: Dictionary = {}           # DecreeData that isn't a policy -> seconds left
var _cooldowns: Dictionary = {}         # DecreeData -> seconds left


func _process(delta: float) -> void:
	for decree: DecreeData in _cooldowns.keys():
		_cooldowns[decree] -= delta
		if _cooldowns[decree] <= 0.0:
			_cooldowns.erase(decree)
	for decree: DecreeData in _lasting.keys():
		_lasting[decree] -= delta
		if _lasting[decree] <= 0.0:
			_lasting.erase(decree)
			Progress.set_bonuses(decree, [])


## Issue a decree, or take back a policy that is in force. Returns why that is not possible,
## or "".
func order(building: Node3D, decree: DecreeData) -> String:
	if is_in_force(decree) and decree.is_policy:
		_policies.erase(decree)
		Progress.set_bonuses(decree, [])
		return ""
	var refusal := problem(building.get_meta("building_data"), decree)
	if refusal != "":
		return refusal
	var missing := Economy.missing(decree.cost)
	if not Economy.try_spend(decree.cost):
		return "Not enough %s. %s costs %s." % [
			" or ".join(missing), decree.display_name, Economy.describe(decree.cost)
		]
	_cooldowns[decree] = decree.cooldown
	Economy.add(decree.yields)
	var rally := training.rally_of(building)
	for data: UnitData in decree.units:
		unit_manager.spawn(data, rally, building, rally)
	training.count_population()
	if not decree.bonuses.is_empty():
		if decree.is_policy:
			_policies.append(decree)
		else:
			_lasting[decree] = decree.duration
		Progress.set_bonuses(decree, decree.bonuses)
	return ""


## Why a decree can't be issued, leaving the cost aside, or "".
func problem(data: BuildingData, decree: DecreeData) -> String:
	var govern := GovernAbility.of(data)
	if govern.level < decree.needs_level:
		return "Upgrade the Town Hall to level %d first." % decree.needs_level
	if _cooldowns.has(decree):
		return "That can be decreed again in %d seconds." % ceili(_cooldowns[decree])
	if decree.is_policy and _policies.size() >= govern.policy_slots:
		return "Only %d %s can be in force. Take one back first." % [
			govern.policy_slots, "policy" if govern.policy_slots == 1 else "policies"
		]
	var population := 0
	for unit: UnitData in decree.units:
		population += unit.population
	if population > 0 and not Economy.can_support(population):
		return "Not enough supplies for that many units."
	return ""


func is_in_force(decree: DecreeData) -> bool:
	return decree in _policies or _lasting.has(decree)


func policies() -> Array[DecreeData]:
	return _policies
