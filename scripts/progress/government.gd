## Government — carries out decrees for the buildings with a GovernAbility, which is the Town
## Hall. Created by main.gd and added as a scene child (NOT an autoload). Decrees can be
## issued while the game is paused; what they give comes at once.
class_name Government
extends Node

## A policy in force has reached its next step.
signal deepened(decree: DecreeData)

## How things stand with a decree.
enum State {
	AVAILABLE,
	IN_FORCE,       ## a policy that can be taken back
	LOCKED,         ## needs a higher level of the Town Hall
	UNKNOWN_UNITS,  ## it brings somebody the player can't train yet
	WAITING,        ## was issued a short while ago
	NO_ROOM,        ## too many policies are in force
	NO_SUPPLIES,
	TOO_EXPENSIVE,
}

# Injected by main.gd before add_child.
var unit_manager: UnitManager = null
var training: Training = null

var _policies: Array[DecreeData] = []   # in force, the oldest first
## DecreeData of a policy -> seconds in force. One that was taken back stays in here until time
## goes on, so that a wrong click can be undone while the game is paused.
var _in_force: Dictionary = {}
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
	for decree: DecreeData in _in_force.keys():
		if decree not in _policies:
			_in_force.erase(decree)
			continue
		var before := step_of(decree)
		_in_force[decree] += delta
		if step_of(decree) != before:
			Progress.set_bonuses(decree, decree.bonuses_at(step_of(decree)))
			deepened.emit(decree)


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
	Economy.gain_from(building, decree.yields)
	var rally := training.rally_of(building)
	for data: UnitData in decree.units:
		unit_manager.spawn(data, rally, building, rally)
	training.count_population()
	if not decree.bonuses.is_empty():
		if decree.is_policy:
			_policies.append(decree)
			_in_force[decree] = _in_force.get(decree, 0.0)
		else:
			_lasting[decree] = decree.duration
		Progress.set_bonuses(decree, decree.bonuses_at(step_of(decree)))
	return ""


func state_of(data: BuildingData, decree: DecreeData) -> State:
	var govern := GovernAbility.of(data)
	if decree in _policies:
		return State.IN_FORCE
	if govern.level < decree.needs_level and not Progress.is_open:
		return State.LOCKED
	if units_problem(decree) != "":
		return State.UNKNOWN_UNITS
	if _cooldowns.has(decree):
		return State.WAITING
	if decree.is_policy and _policies.size() >= govern.policy_slots:
		return State.NO_ROOM
	if decree.population() > 0 and not Economy.can_support(decree.population()):
		return State.NO_SUPPLIES
	if not Economy.can_afford(decree.cost):
		return State.TOO_EXPENSIVE
	return State.AVAILABLE


## A decree brings only units that the player could train. Says what is missing for that, or "".
func units_problem(decree: DecreeData) -> String:
	for unit: UnitData in decree.units:
		if Progress.problem(unit) != "":
			return "%s: %s" % [unit.display_name, Progress.problem(unit)]
	return ""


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
		State.UNKNOWN_UNITS:
			return units_problem(decree)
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


## The step that a policy is at, or would start at if it were issued now. 1 for an order.
func step_of(decree: DecreeData) -> int:
	return decree.step_after(_in_force.get(decree, 0.0))


## Seconds until a policy in force reaches its next step, or 0 if it is at the last one.
func next_step_in(decree: DecreeData) -> int:
	if decree not in _policies or step_of(decree) >= decree.most_steps:
		return 0
	return ceili(step_of(decree) * decree.step_time - _in_force[decree])


func policies() -> Array[DecreeData]:
	return _policies


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

func save() -> Dictionary:
	return {
		"policies": SaveLinks.paths_of(_policies), "in_force": _by_path(_in_force),
		"lasting": _by_path(_lasting),
		"cooldowns": _by_path(_cooldowns),
	}


func restore(saved: Dictionary) -> void:
	_policies.assign(SaveLinks.all_at(saved["policies"]))
	# Older saved games don't know how long a policy has been in force.
	_in_force = _by_decree(saved.get("in_force", {}))
	for decree: DecreeData in _policies:
		_in_force[decree] = _in_force.get(decree, 0.0)
	_lasting = _by_decree(saved["lasting"])
	_cooldowns = _by_decree(saved["cooldowns"])
	for decree: DecreeData in _policies + _lasting.keys():
		Progress.set_bonuses(decree, decree.bonuses_at(step_of(decree)))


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
