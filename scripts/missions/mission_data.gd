## MissionData — what has to be done to capture a world.
class_name MissionData
extends Resource

@export var id: String = ""
@export var display_name: String = ""

## How it is played.
@export var mode: GameMode = null

## All of them have to be reached.
@export var goals: Array[MissionGoal] = []

## What the quartermaster teaches during it, or null. Only the first expedition of a campaign
## gets it, see Campaign.lesson.
@export var tutorial: TutorialData = null

## What the faction pays for it, as resource id -> amount in orbit.
@export var reward: Dictionary = {}

## Turtling doesn't last: from wave presses_from on, each wave is stronger by this share than the one
## before, on top of what the WaveSchedule says. 0 never is. That goes into more dangerous locals, not
## into more light ones.
@export var presses: float = 0.0
@export var presses_from: int = 6
## Each settlement that is destroyed takes so many waves of that away again.
@export var eased_by: int = 3

## No longer offered. Only runs that were saved with it still have it, and the Handbook leaves
## it out.
@export var is_retired: bool = false


func brief() -> String:
	return " ".join(briefs())


## What wins it, a sentence for each goal, and one for the other way if there is one.
## `shipping` is as in RunSetup.
func briefs(shipping: float = 1.0) -> PackedStringArray:
	var result := PackedStringArray()
	for goal: MissionGoal in goals:
		result.append(goal.brief(shipping))
	if other_way() != null:
		result.append("Or: %s" % other_way().brief())
	return result


## What else wins it, or null if that is all it asks for anyway.
func other_way() -> MissionGoal:
	if mode == null or mode.always_wins == null:
		return null
	if goals.size() == 1 and goals[0].brief() == mode.always_wins.brief():
		return null
	return mode.always_wins


## See WavePlan.count.
func wave_count() -> int:
	return goals.reduce(
		func(most: int, goal: MissionGoal) -> int: return maxi(most, goal.wave_count()), 0)
