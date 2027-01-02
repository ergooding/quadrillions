## Improvements — makes single things about a building better, each apart from the others.
## See ImprovementData. Created by main.gd and added as a scene child (NOT an autoload). Orders
## can be given while the game is paused; only the work itself waits.
##
## Different improvements of one building go on side by side. The levels a building has are
## kept on its node, so that whoever has the node can ask for them.
class_name Improvements
extends Node

## Emitted when a building has reached the next level of an improvement.
signal improved(building: Node3D, what: ImprovementData, level: int)

const LEVELS: StringName = &"improvement_levels"
const ATTACK: StringName = &"improved_attack"

var _jobs: Dictionary = {}   # building node -> {ImprovementData: seconds left}


func _ready() -> void:
	# For one the player demolishes, main.gd calls cancel_all, which gives the cost back.
	BuildGrid.building_destroyed.connect(func(building: Node3D, _data: BuildingData) -> void:
		_jobs.erase(building))
	BuildGrid.building_upgraded.connect(
		func(building: Node3D, _old_data: BuildingData, _data: BuildingData) -> void:
			if building.has_meta(LEVELS):
				set_levels(building, levels_of(building)))
	Progress.assets_changed.connect(func() -> void:
		for building: Node3D in BuildGrid.buildings_by_age():
			if building.has_meta(LEVELS):
				set_levels(building, levels_of(building)))


func _process(delta: float) -> void:
	for building: Node3D in _jobs.keys():
		var jobs: Dictionary = _jobs[building]
		for what: ImprovementData in jobs.keys():
			jobs[what] -= delta
			if jobs[what] <= 0.0:
				_finish(building, what)


## Finish everything that is being improved now, also while paused. For DebugMode.
func finish_all() -> void:
	for building: Node3D in _jobs.keys():
		for what: ImprovementData in jobs_of(building):
			_finish(building, what)


func _finish(building: Node3D, what: ImprovementData) -> void:
	_end(building, what)
	var levels := levels_of(building)
	for other: ImprovementData in levels.keys():
		if shares_slot(what, other):
			levels.erase(other)
	levels[what] = level_of(building, what) + 1
	set_levels(building, levels)
	improved.emit(building, what, levels[what])


# ---------------------------------------------------------------------------
# What a building has
# ---------------------------------------------------------------------------

## A copy of a building's levels, as ImprovementData -> level.
static func levels_of(building: Node3D) -> Dictionary:
	return building.get_meta(LEVELS, {}).duplicate()


static func level_of(building: Node3D, what: ImprovementData) -> int:
	return building.get_meta(LEVELS, {}).get(what, 0)


## Whether two of them can't be on one building together.
static func shares_slot(a: ImprovementData, b: ImprovementData) -> bool:
	return a != b and a.slot != "" and a.slot == b.slot


## Whether two buildings are equally far with every improvement.
static func have_same_levels(a: Node3D, b: Node3D) -> bool:
	return a.get_meta(LEVELS, {}) == b.get_meta(LEVELS, {})


## Such as "Damage II, Range I", in the order of the buttons, or "" for none. What every
## building has from the start is always in it.
static func describe_levels(building: Node3D) -> String:
	var parts := PackedStringArray()
	for what: ImprovementData in (building.get_meta("building_data") as BuildingData).improvements:
		if what.shown_level(level_of(building, what)) > 0:
			parts.append(what.level_name(level_of(building, what)))
	return ", ".join(parts)


static func set_levels(building: Node3D, levels: Dictionary) -> void:
	building.set_meta(LEVELS, levels)
	building.set_meta(ATTACK, _improve(AttackAbility.of(building.get_meta("building_data")), levels))
	BuildGrid.building_improved.emit(building)


## Forget the levels of a building that turned into one without improvements.
static func clear(building: Node3D) -> void:
	building.remove_meta(LEVELS)
	building.remove_meta(ATTACK)


## The attack of a building with its improvements, or null. Use this instead of
## AttackAbility.of for a building that is there.
static func attack_of(building: Node3D) -> AttackAbility:
	if building.has_meta(ATTACK):   # not there for a building that can't attack
		return building.get_meta(ATTACK)
	return AttackAbility.of(building.get_meta("building_data"))


## How much faster than at first the gatherers of a building work.
static func gather_factor_of(building: Node3D) -> float:
	return _factor_of(building, func(step: ImprovementStep) -> float: return step.gather_factor)


## How much more than at first a building brings in by itself.
static func income_factor_of(building: Node3D) -> float:
	return _factor_of(building, func(step: ImprovementStep) -> float: return step.income_factor)


static func _factor_of(building: Node3D, factor: Callable) -> float:
	var result := 1.0
	var levels := levels_of(building)
	for what: ImprovementData in levels:
		if levels[what] > 0:
			result *= factor.call(what.steps[levels[what] - 1])
	return result


static func _improve(attack: AttackAbility, levels: Dictionary) -> AttackAbility:
	if attack == null:
		return null
	# The one in the data file serves every building of the type.
	var result: AttackAbility = attack.duplicate()
	for what: ImprovementData in levels:
		var step := what.steps[levels[what] - 1]
		result.damage *= step.damage_factor
		result.interval /= step.speed_factor
		# Faster means more rounds, not a shorter salvo, so that loading counts for as much as before.
		result.rounds = roundi(result.rounds * step.speed_factor)
		result.reach *= step.reach_factor
		result.full_reach *= step.reach_factor
		if not step.types.is_empty():
			result.types = step.types
		if step.element != null:
			result.elements = [step.element]
			result.ignites = maxf(result.ignites, step.element.ignites)
			if result.push == null:   # an explosion stays one of fire
				result.shot_color = step.element.color
	# Shots that hurt more look bigger, but not by as much, or they would hide the fight.
	if result.look != null and result.damage > attack.damage:
		result.look = result.look.enlarged(sqrt(result.damage / attack.damage))
	return result


## What all these levels cost together.
static func price_of(levels: Dictionary) -> Dictionary:
	var total: Dictionary = {}
	for what: ImprovementData in levels:
		for step: ImprovementStep in what.steps.slice(0, levels[what]):
			total = Economy.sum(total, step.cost)
	return total


# ---------------------------------------------------------------------------
# Orders
# ---------------------------------------------------------------------------

## The buildings that the next order for a group improves: the ones furthest behind, so that
## all of them get the same step for the same price. Empty if none can go further now.
func next_in(buildings: Array[Node3D], what: ImprovementData) -> Array[Node3D]:
	var result: Array[Node3D] = []
	var least := what.steps.size()
	for building: Node3D in buildings:
		var level := level_of(building, what)
		if is_improving(building, what) or is_slot_busy(building, what) or level > least or level == what.steps.size():
			continue
		if level < least:
			least = level
			result.clear()
		result.append(building)
	return result


## Pay for the next level of an improvement and start on it. Returns why that is not
## possible, or "".
func order(building: Node3D, what: ImprovementData) -> String:
	if what not in (building.get_meta("building_data") as BuildingData).improvements:
		return "That building can't be improved like that."
	if is_improving(building, what):
		return "It is already being worked on."
	if is_slot_busy(building, what):
		return "Something else of that kind is being put in. Wait for it, or cancel it."
	var level := level_of(building, what)
	if level == what.steps.size():
		return "It can't get any better."
	var step := what.steps[level]
	if step.problem() != "":
		return step.problem()
	var missing := Economy.missing(step.cost)
	if not Economy.try_spend(step.cost):
		return "Not enough %s. %s costs %s." % [
			" or ".join(missing), what.level_name(level + 1), Economy.describe(step.cost)
		]
	if not _jobs.has(building):
		_jobs[building] = {}
	_jobs[building][what] = step.time
	return ""


## Why these buildings together can't have an improvement because of what others have, or "". Only a
## few different elements can be in use at once; the Town Hall says how many. What buildings have
## already stays, also if there is less room later.
func room_problem(buildings: Array[Node3D], what: ImprovementData) -> String:
	if Progress.is_open or what.steps[0].element == null:
		return ""
	var room := Progress.element_slots()
	if room == 0:
		return "Elements need Town Hall II."
	if _with(elements_in_use(buildings), what).size() > room:
		return "No room. Take %s out of all towers first." % " or ".join(elements_in_use().map(
			func(other: ImprovementData) -> String: return other.display_name))
	# If there is only room once all of these have it, they can't stop halfway.
	if buildings.size() > 1 and _with(elements_in_use([buildings[0]]), what).size() > room:
		var cost: Dictionary = {}
		for building: Node3D in buildings:
			cost = Economy.sum(cost, what.steps[0].cost)
		if not Economy.can_afford(cost):
			return "All %d have to change together, for %s." % [buildings.size(), Economy.describe(cost)]
	return ""


## The elements that buildings have or are getting, apart from some of the buildings.
func elements_in_use(without: Array = []) -> Array[ImprovementData]:
	var result: Array[ImprovementData] = []
	for building: Node3D in BuildGrid.buildings_by_age():
		if building not in without:
			for what: ImprovementData in elements_of(building):
				result = _with(result, what)
	return result


## The same for one building. It can be two while one takes the place of another.
func elements_of(building: Node3D) -> Array[ImprovementData]:
	var result: Array[ImprovementData] = []
	for what: ImprovementData in levels_of(building).keys() + jobs_of(building).keys():
		if what.steps[0].element != null:
			result = _with(result, what)
	return result


static func _with(all: Array[ImprovementData], what: ImprovementData) -> Array[ImprovementData]:
	return all if what in all else all + ([what] as Array[ImprovementData])


## Take the element out of a building. Nothing is given back, except for one that is being put in.
## Returns that.
func clear_element(building: Node3D) -> Dictionary:
	var refund: Dictionary = {}
	var levels := levels_of(building)
	for what: ImprovementData in elements_of(building):
		refund = Economy.sum(refund, cancel(building, what))
		levels.erase(what)
	set_levels(building, levels)
	return refund


## Stop working on an improvement and give back what the step cost. Returns those amounts.
func cancel(building: Node3D, what: ImprovementData) -> Dictionary:
	if not is_improving(building, what):
		return {}
	_end(building, what)
	var refund := what.steps[level_of(building, what)].cost
	Economy.gain_from(building, refund)
	return refund


func cancel_all(building: Node3D) -> Dictionary:
	var refund: Dictionary = {}
	for what: ImprovementData in jobs_of(building):
		refund = Economy.sum(refund, cancel(building, what))
	return refund


func is_improving(building: Node3D, what: ImprovementData) -> bool:
	return _jobs.has(building) and _jobs[building].has(what)


## Whether another one that would take its place is being worked on.
func is_slot_busy(building: Node3D, what: ImprovementData) -> bool:
	return jobs_of(building).keys().any(
		func(other: ImprovementData) -> bool: return shares_slot(what, other))


## What is being improved, as ImprovementData -> seconds left.
func jobs_of(building: Node3D) -> Dictionary:
	return _jobs.get(building, {}).duplicate()


func _end(building: Node3D, what: ImprovementData) -> void:
	_jobs[building].erase(what)
	if _jobs[building].is_empty():
		_jobs.erase(building)


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

## The levels of a building, as the path of an ImprovementData -> level.
static func save_levels(building: Node3D) -> Dictionary:
	return _by_path(levels_of(building))


static func restore_levels(building: Node3D, saved: Dictionary) -> void:
	if not saved.is_empty():
		set_levels(building, _by_data(saved))


## What is being improved.
func save(links: SaveLinks) -> Dictionary:
	var result: Dictionary = {}
	for building: Node3D in _jobs:
		result[links.number_of(building)] = _by_path(_jobs[building])
	return result


func restore(saved: Dictionary, links: SaveLinks) -> void:
	for number: int in saved:
		_jobs[links.building(number)] = _by_data(saved[number])


static func _by_path(by_data: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for what: ImprovementData in by_data:
		result[SaveLinks.path_of(what)] = by_data[what]
	return result


static func _by_data(by_path: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for path: String in by_path:
		result[SaveLinks.data_at(path) as ImprovementData] = by_path[path]
	return result
