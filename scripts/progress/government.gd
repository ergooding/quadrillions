## Government — carries out decrees for the buildings with a GovernAbility, which is the Town
## Hall. Created by main.gd and added as a scene child (NOT an autoload). Decrees can be
## issued while the game is paused; what they give comes at once.
class_name Government
extends Node

## How things stand with a decree.
enum State {
	AVAILABLE,
	IN_FORCE,       ## a policy that can be taken back
	LOCKED,         ## needs a higher level of the Town Hall
	WAITING,        ## was issued a short while ago
	NO_ROOM,        ## too many policies are in force
	NO_SUPPLIES,
	TOO_EXPENSIVE,
}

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
	if decree in _policies:
		_policies.erase(decree)
		Progress.set_bonuses(decree, [])
		return ""
	var refusal := problem(building.get_meta("building_data"), decree)
	if refusal != "":
		return refusal
	Economy.try_spend(decree.cost)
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


func state_of(data: BuildingData, decree: DecreeData) -> State:
	var govern := GovernAbility.of(data)
	if decree in _policies:
		return State.IN_FORCE
	if govern.level < decree.needs_level:
		return State.LOCKED
	if _cooldowns.has(decree):
		return State.WAITING
	if decree.is_policy and _policies.size() >= govern.policy_slots:
		return State.NO_ROOM
	if decree.population() > 0 and not Economy.can_support(decree.population()):
		return State.NO_SUPPLIES
	if not Economy.can_afford(decree.cost):
		return State.TOO_EXPENSIVE
	return State.AVAILABLE


## Why a decree can't be issued, or "".
func problem(data: BuildingData, decree: DecreeData) -> String:
	match state_of(data, decree):
		State.LOCKED:
			return "Upgrade the Town Hall to level %d first." % decree.needs_level
		State.WAITING:
			return "That can be decreed again in %d seconds." % cooldown_of(decree)
		State.NO_ROOM:
			var slots := GovernAbility.of(data).policy_slots
			return "Only %d %s can be in force. Take one back first." % [
				slots, "policy" if slots == 1 else "policies"
			]
		State.NO_SUPPLIES:
			return "Not enough supplies for that many units."
		State.TOO_EXPENSIVE:
			return "Not enough %s. %s costs %s." % [
				" or ".join(Economy.missing(decree.cost)), decree.display_name,
				Economy.describe(decree.cost)
			]
	return ""


## Seconds before it can be issued again.
func cooldown_of(decree: DecreeData) -> int:
	return ceili(_cooldowns.get(decree, 0.0))


## Seconds that the bonuses of an order still last.
func time_left(decree: DecreeData) -> int:
	return ceili(_lasting.get(decree, 0.0))


func policies() -> Array[DecreeData]:
	return _policies


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

func save() -> Dictionary:
	return {
		"policies": SaveLinks.paths_of(_policies), "lasting": _by_path(_lasting),
		"cooldowns": _by_path(_cooldowns),
	}


func restore(saved: Dictionary) -> void:
	_policies.assign(SaveLinks.all_at(saved["policies"]))
	_lasting = _by_decree(saved["lasting"])
	_cooldowns = _by_decree(saved["cooldowns"])
	for decree: DecreeData in _policies + _lasting.keys():
		Progress.set_bonuses(decree, decree.bonuses)


static func _by_path(by_decree: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for decree: DecreeData in by_decree:
		result[SaveLinks.path_of(decree)] = by_decree[decree]
	return result


static func _by_decree(by_path: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for path: String in by_path:
		result[SaveLinks.data_at(path) as DecreeData] = by_path[path]
	return result
