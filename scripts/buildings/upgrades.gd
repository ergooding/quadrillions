## Upgrades — turns buildings into their next level.
## Created by main.gd and added as a scene child (NOT an autoload). Orders can be
## given while the game is paused; only the upgrading itself waits.
##
## A level is a building type of its own, named in `upgrades` in the data file of the
## level before. If that names several, the player picks one, which rules out the others. The building keeps working while it is being upgraded.
class_name Upgrades
extends Node

## Emitted when a building has reached its next level.
signal upgraded(building: Node3D, data: BuildingData)
## Emitted when one was ordered, called off or finished.
signal orders_changed

# Injected by main.gd before add_child.
var placer: BuildingPlacer = null

var _time_left: Dictionary = {}   # building node -> seconds
var _next: Dictionary = {}        # the same node -> the level it is becoming


func _ready() -> void:
	# For one the player demolishes, main.gd calls cancel, which gives the cost back.
	BuildGrid.building_destroyed.connect(func(building: Node3D, _data: BuildingData) -> void:
		_forget(building))


func _process(delta: float) -> void:
	for building: Node3D in _time_left.keys():
		_time_left[building] -= delta
		if _time_left[building] <= 0.0:
			_finish(building)
		else:
			var next := next_of(building)
			BuildingLook.of(building).show_change(next, 1.0 - _time_left[building] / next.build_time)


## Finish every upgrade now, also while paused. For DebugMode.
func finish_all() -> void:
	for building: Node3D in _time_left.keys():
		_finish(building)


func _finish(building: Node3D) -> void:
	var next := next_of(building)
	_forget(building)
	BuildGrid.upgrade_building(building, next)
	placer.dress(building, next)
	upgraded.emit(building, next)


## Pay for one of a building's next levels and start on it. Returns why that is not
## possible, or "".
func order(building: Node3D, next: BuildingData) -> String:
	var data: BuildingData = building.get_meta("building_data")
	if next not in data.upgrades and next not in data.can_carry:
		return "That building can't be upgraded to that."
	if is_upgrading(building):
		return "It is already being upgraded."
	if Progress.problem(next) != "":
		return Progress.problem(next)
	if next.is_only_one and _has_the_only_one():
		return "There can only be one of these at a time."
	if not Economy.can_think_for(next.intelligence - data.intelligence):
		return BuildingPlacer.NO_INTELLIGENCE
	var missing := Economy.missing(next.cost)
	if not Economy.try_spend(next.cost):
		return "Not enough %s. The upgrade costs %s." % [
			" or ".join(missing), Economy.describe(next.cost)
		]
	_time_left[building] = next.build_time
	_next[building] = next
	orders_changed.emit()
	return ""


## True if there is one of those of which there can only be one, or one is on its way.
func _has_the_only_one() -> bool:
	var types := BuildGrid.buildings_by_age().map(
		func(building: Node3D) -> BuildingData: return building.get_meta("building_data"))
	return (types + _next.values()).any(func(data: BuildingData) -> bool: return data.is_only_one)


## Stop upgrading a building and give back what it cost. Returns those amounts.
func cancel(building: Node3D) -> Dictionary:
	if not is_upgrading(building):
		return {}
	var refund := next_of(building).cost
	_forget(building)
	BuildingLook.of(building).cancel_change()
	Economy.gain_from(building, refund)
	return refund


func is_upgrading(building: Node3D) -> bool:
	return _time_left.has(building)


## Seconds until the building's next level is done.
func time_left(building: Node3D) -> float:
	return _time_left.get(building, 0.0)


## The level a building is becoming, or null.
func next_of(building: Node3D) -> BuildingData:
	return _next.get(building)


func _forget(building: Node3D) -> void:
	_time_left.erase(building)
	if _next.erase(building):
		orders_changed.emit()


## What all buildings that are being upgraded will take up of the intelligence on top.
func intelligence_to_come() -> int:
	var result := 0
	for building: Node3D in _next:
		result += _next[building].intelligence - (
			building.get_meta("building_data") as BuildingData).intelligence
	return result


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

func save(links: SaveLinks) -> Dictionary:
	var result: Dictionary = {}
	for building: Node3D in _next:
		result[links.number_of(building)] = [SaveLinks.path_of(_next[building]), _time_left[building]]
	return result


func restore(saved: Dictionary, links: SaveLinks) -> void:
	for number: int in saved:
		var building := links.building(number)
		var next := SaveLinks.data_at(saved[number][0]) as BuildingData
		_next[building] = next
		_time_left[building] = saved[number][1]
		BuildingLook.of(building).show_change(next, 1.0 - _time_left[building] / next.build_time)
	orders_changed.emit()
