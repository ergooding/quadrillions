## Research — works out technologies in every building with a ResearchAbility, one at a time
## in each. Created by main.gd and added as a scene child (NOT an autoload). Orders can be
## given while the game is paused; only the research itself waits.
## Progress keeps what is known.
class_name Research
extends Node

signal learned(tech: TechData)


## A building that is working something out.
class Work:
	var tech: TechData
	var time_left: float


var _works: Dictionary = {}   # building node -> Work


func _ready() -> void:
	# For one the player demolishes, main.gd calls cancel, which gives the cost back.
	BuildGrid.building_destroyed.connect(func(building: Node3D, _data: BuildingData) -> void:
		_works.erase(building))


func _process(delta: float) -> void:
	for building: Node3D in _works.keys():
		var work: Work = _works[building]
		var ability := ResearchAbility.of(building.get_meta("building_data"))
		work.time_left -= delta * ability.power * Progress.factor(StatBonus.Stat.RESEARCH_SPEED)
		if work.time_left <= 0.0:
			_finish(building)


## Finish all research now, also while paused. For DebugMode.
func finish_all() -> void:
	for building: Node3D in _works.keys():
		_finish(building)


func _finish(building: Node3D) -> void:
	var tech := tech_of(building)
	_works.erase(building)
	Progress.learn(tech)
	learned.emit(tech)


## Pay for a technology and start on it. Returns why that is not possible, or "".
func order(building: Node3D, tech: TechData) -> String:
	var refusal := problem(tech)
	if refusal != "":
		return refusal
	if is_busy(building):
		return "This building is already working on %s." % tech_of(building).display_name
	var missing := Economy.missing(tech.cost)
	if not Economy.try_spend(tech.cost):
		return "Not enough %s. %s costs %s." % [
			" or ".join(missing), tech.display_name, Economy.describe(tech.cost)
		]
	var work := Work.new()
	work.tech = tech
	work.time_left = tech.research_time
	_works[building] = work
	return ""


## Why a technology can't be researched now, leaving the cost aside, or "".
func problem(tech: TechData) -> String:
	if Progress.knows(tech.id):
		return "%s is already known." % tech.display_name
	if tech is UnitUpgradeData and (tech as UnitUpgradeData).is_ruled_out():
		return "You have chosen another way for this unit."
	if is_researching(tech):
		return "%s is already being researched." % tech.display_name
	if tech is UnitUpgradeData and _works.values().any(func(work: Work) -> bool:
		return (tech as UnitUpgradeData).is_instead_of(work.tech)):
		return "The other choice is being researched. Stop that first."
	var missing := tech.missing()
	if not missing.is_empty():
		var names := PackedStringArray()
		for needed: TechData in missing:
			names.append(needed.display_name)
		return "Research %s first." % " and ".join(names)
	return Progress.problem(tech)


## Stop a building's research and give back what it cost. Returns those amounts.
func cancel(building: Node3D) -> Dictionary:
	if not is_busy(building):
		return {}
	var refund := tech_of(building).cost
	_works.erase(building)
	Economy.gain_from(building, refund)
	return refund


## Every building that is working something out.
func busy_buildings() -> Array:
	return _works.keys()


func is_busy(building: Node3D) -> bool:
	return _works.has(building)


## What a building is working on, or null.
func tech_of(building: Node3D) -> TechData:
	return _works[building].tech if is_busy(building) else null


func is_researching(tech: TechData) -> bool:
	return _works.values().any(func(work: Work) -> bool: return work.tech == tech)


## Seconds until a building is done, at the speed of now.
func time_left(building: Node3D) -> float:
	if not is_busy(building):
		return 0.0
	var ability := ResearchAbility.of(building.get_meta("building_data"))
	return _works[building].time_left / (
		ability.power * Progress.factor(StatBonus.Stat.RESEARCH_SPEED)
	)


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

func save(links: SaveLinks) -> Dictionary:
	var works: Dictionary = {}
	for building: Node3D in _works:
		works[links.number_of(building)] = [
			SaveLinks.path_of(_works[building].tech), _works[building].time_left]
	return {"works": works}


func restore(saved: Dictionary, links: SaveLinks) -> void:
	for number: int in saved["works"]:
		var work := Work.new()
		work.tech = SaveLinks.data_at(saved["works"][number][0]) as TechData
		if work.tech == null:
			continue   # it has left the game since
		if ResearchAbility.of(links.building(number).get_meta("building_data")) == null:
			Economy.add(work.tech.cost)   # another building does that now
			continue
		work.time_left = saved["works"][number][1]
		_works[links.building(number)] = work
