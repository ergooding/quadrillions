## Mission — watches how far along the goals of the run are.
## Created by main.gd and added as a scene child (NOT an autoload).
class_name Mission
extends Node

## All goals are reached.
signal completed

## A project that is started brings on the final assault within this many seconds.
const ASSAULT_WARNING: float = 45.0
## Seconds between two looks at how far along everything is.
const CHECK_INTERVAL: float = 0.1

const SAVED: Array[StringName] = [
	&"is_last_wave_beaten", &"is_assault_beaten", &"has_project", &"_is_completed",
	&"_has_assault_come",
]

# Set by main.gd before add_child.
var data: MissionData = null
var horde_manager: HordeManager = null
var research: Research = null
var orbit: Orbit = null

## What the goals ask about. Once true, they stay so.
var is_last_wave_beaten: bool = false
var is_assault_beaten: bool = false
var has_project: bool = false

var _is_completed: bool = false
var _check_left: float = 0.0
var _has_assault_come: bool = false


func _ready() -> void:
	research.project_started.connect(func(_tech: TechData) -> void:
		horde_manager.get_wave_spawner().call_assault(ASSAULT_WARNING))
	research.learned.connect(func(tech: TechData) -> void:
		has_project = has_project or tech.is_project)


func _process(delta: float) -> void:
	_check_left -= delta
	if _is_completed or _check_left > 0.0:
		return
	_check_left = CHECK_INTERVAL
	var spawner := horde_manager.get_wave_spawner()
	var is_assault_coming := spawner.is_spawning() and spawner.is_assault()
	_has_assault_come = _has_assault_come or is_assault_coming
	if horde_manager.all_units_dead() and not spawner.is_spawning():
		is_last_wave_beaten = is_last_wave_beaten or spawner.is_done()
	# Later waves may be on the map already, and don't count.
	if _has_assault_come and not is_assault_coming and not is_assault_beaten:
		is_assault_beaten = not horde_manager.is_assault_alive()
	if spawner.are_natives_beaten() and horde_manager.all_units_dead():
		# Nobody is left who could come.
		is_assault_beaten = true
	var other := data.other_way()
	if (
			data.goals.all(func(goal: MissionGoal) -> bool: return goal.is_done(self))
			or other != null and other.is_done(self)):
		_is_completed = true
		completed.emit()


## The wave that is on its way or comes next, counted from 1.
func current_wave() -> int:
	return horde_manager.get_wave_spawner().current_wave_index() + 1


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
