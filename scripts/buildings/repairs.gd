## Repairs — restores the health of buildings for a part of what they cost, as long as the
## resources last. Created by main.gd and added as a scene child (NOT an autoload). Like an
## upgrade it needs no workers. What it takes is in BuildingData.
class_name Repairs
extends Node

## A building stops being repaired because there is not enough of something.
signal ran_out(building: Node3D, missing: PackedStringArray)

## Seconds between two bits of work.
const INTERVAL: float = 0.5

# Injected by main.gd before add_child.
var placer: BuildingPlacer = null

var _owed: Dictionary = {}   # building under repair -> what is to be paid, as id -> fraction
var _left: float = INTERVAL


func _ready() -> void:
	BuildGrid.building_unregistered.connect(func(building: Node3D, _data: BuildingData) -> void:
		_owed.erase(building))


func _process(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	_left += INTERVAL
	for building: Node3D in _owed.keys():
		_repair(building)


func is_repairing(building: Node3D) -> bool:
	return _owed.has(building)


func is_damaged(building: Node3D) -> bool:
	var data: BuildingData = building.get_meta("building_data")
	return not BuildGrid.is_site(building) and BuildGrid.get_health(building) < data.full_health()


## Start on a damaged building. Returns false if there is nothing to do.
func start(building: Node3D) -> bool:
	if not is_damaged(building):
		return false
	if not is_repairing(building):
		_owed[building] = {}
	return true


func stop(building: Node3D) -> void:
	_owed.erase(building)


## What it takes to repair a building from nothing.
func full_cost(building: Node3D) -> Dictionary:
	var data: BuildingData = building.get_meta("building_data")
	if not data.repair_cost.is_empty():
		return data.repair_cost
	var result: Dictionary = {}
	var cost := placer.cost_of(building)
	for type: String in cost:
		result[type] = ceili(cost[type] * data.repair_share)
	return result


## What is still to be paid to repair a building completely, about.
func cost_left(building: Node3D) -> Dictionary:
	var data: BuildingData = building.get_meta("building_data")
	var damage := 1.0 - BuildGrid.get_health(building) / data.full_health()
	var result: Dictionary = {}
	var cost := full_cost(building)
	for type: String in cost:
		result[type] = ceili(cost[type] * damage)
	return result


func _repair(building: Node3D) -> void:
	var data: BuildingData = building.get_meta("building_data")
	var health := BuildGrid.get_health(building)
	var part := minf(INTERVAL / data.repair_time, 1.0 - health / data.full_health())
	var owed: Dictionary = _owed[building]
	var bill: Dictionary = {}
	var cost := full_cost(building)
	for type: String in cost:
		owed[type] = owed.get(type, 0.0) + cost[type] * part
		if owed[type] >= 1.0:
			bill[type] = int(owed[type])
	if not Economy.try_spend(bill):
		_owed.erase(building)
		ran_out.emit(building, Economy.missing(bill))
		return
	for type: String in bill:
		owed[type] -= bill[type]
	health = minf(health + data.full_health() * part, data.full_health())
	BuildGrid.restore_health(building, health)
	if health >= data.full_health():
		_owed.erase(building)
