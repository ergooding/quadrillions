## Mission — watches how far along the goals of the run are.
## Created by main.gd and added as a scene child (NOT an autoload).
class_name Mission
extends Node

## All goals are reached.
signal completed

## Seconds between two looks at how far along everything is.
const CHECK_INTERVAL: float = 0.1

const SAVED: Array[StringName] = [&"is_last_wave_beaten", &"_is_completed"]

# Set by main.gd before add_child.
var data: MissionData = null
var horde_manager: HordeManager = null
var orbit: Orbit = null
## As in RunSetup.
var shipping: float = 1.0

## What the goals ask about. Once true, it stays so.
var is_last_wave_beaten: bool = false

var _is_completed: bool = false
var _check_left: float = 0.0


func _process(delta: float) -> void:
	_check_left -= delta
	if _is_completed or _check_left > 0.0:
		return
	_check_left = CHECK_INTERVAL
	var spawner := horde_manager.get_wave_spawner()
	if horde_manager.all_units_dead() and not spawner.is_spawning():
		is_last_wave_beaten = is_last_wave_beaten or spawner.is_done()
	var other := data.other_way()
	if (
			data.goals.all(func(goal: MissionGoal) -> bool: return goal.is_done(self))
			or other != null and other.is_done(self)):
		_is_completed = true
		completed.emit()


## The wave that is on its way or comes next, counted from 1.
func current_wave() -> int:
	return horde_manager.get_wave_spawner().current_wave_index() + 1


## True if what is sent up of a resource counts for a goal, so that bringing it down sets that back.
func counts_shipments_of(type: String) -> bool:
	return data.goals.any(func(goal: MissionGoal) -> bool:
		return goal is ExportGoal and type in (goal as ExportGoal).amounts)


## A short line for every goal, and one for the other way to win.
func status() -> PackedStringArray:
	var result := PackedStringArray()
	for goal: MissionGoal in data.goals:
		result.append(goal.status(self) if not goal.is_done(self) else "Done: " + goal.status(self))
	if data.other_way() != null:
		result.append("Or: " + data.other_way().status(self))
	return result


func save() -> Dictionary:
	return SaveLinks.pick(self, SAVED)


func restore(saved: Dictionary) -> void:
	SaveLinks.put(self, SAVED, saved)
