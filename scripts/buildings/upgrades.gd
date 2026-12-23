## Upgrades — turns buildings into their next level.
## Created by main.gd and added as a scene child (NOT an autoload). Orders can be
## given while the game is paused; only the upgrading itself waits.
##
## A level is a building type of its own, named by `upgrade` in the data file of the
## level before. The building keeps working while it is being upgraded.
class_name Upgrades
extends Node

## Emitted when a building has reached its next level.
signal upgraded(building: Node3D, data: BuildingData)

# Injected by main.gd before add_child.
var placer: BuildingPlacer = null

var _time_left: Dictionary = {}   # building node -> seconds


func _ready() -> void:
	# For one the player demolishes, main.gd calls cancel, which gives the cost back.
	BuildGrid.building_destroyed.connect(func(building: Node3D, _data: BuildingData) -> void:
		_time_left.erase(building))


func _process(delta: float) -> void:
	for building: Node3D in _time_left.keys():
		_time_left[building] -= delta
		if _time_left[building] <= 0.0:
			_time_left.erase(building)
			var next := _next_of(building)
			BuildGrid.upgrade_building(building, next)
			placer.dress(building, next)
			upgraded.emit(building, next)


## Pay for a building's next level and start on it. Returns why that is not
## possible, or "".
func order(building: Node3D) -> String:
	var next := _next_of(building)
	if next == null:
		return "That building can't be upgraded."
	if is_upgrading(building):
		return "It is already being upgraded."
	var missing := Economy.missing(next.cost)
	if not Economy.try_spend(next.cost):
		return "Not enough %s. The upgrade costs %s." % [
			" or ".join(missing), Economy.describe(next.cost)
		]
	_time_left[building] = next.build_time
	return ""


## Stop upgrading a building and give back what it cost. Returns those amounts.
func cancel(building: Node3D) -> Dictionary:
	if not is_upgrading(building):
		return {}
	_time_left.erase(building)
	var refund := _next_of(building).cost
	Economy.add(refund)
	return refund


func is_upgrading(building: Node3D) -> bool:
	return _time_left.has(building)


## Seconds until the building's next level is done.
func time_left(building: Node3D) -> float:
	return _time_left.get(building, 0.0)


func _next_of(building: Node3D) -> BuildingData:
	return (building.get_meta("building_data") as BuildingData).upgrade
