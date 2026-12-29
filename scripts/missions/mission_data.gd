## MissionData — what has to be done to capture a world.
class_name MissionData
extends Resource

@export var id: String = ""
@export var display_name: String = ""

## How it is played.
@export var mode: GameMode = null

## All of them have to be reached.
@export var goals: Array[MissionGoal] = []

## An assault that is called early is at least as strong as with this many waves before it, so
## that preparing in peace doesn't make it small.
@export var least_assault: int = 0

## What the quartermaster teaches during it, or null. Only the first expedition of a campaign
## gets it, see Campaign.lesson.
@export var tutorial: TutorialData = null

## What the faction pays for it, as resource id -> amount in orbit.
@export var reward: Dictionary = {}

## No longer offered. Only runs that were saved with it still have it, and the Handbook leaves
## it out.
@export var is_retired: bool = false


func brief() -> String:
	return " ".join(briefs())


## What wins it, a sentence for each goal, and one for the other way if there is one.
func briefs() -> PackedStringArray:
	var result := PackedStringArray()
	for goal: MissionGoal in goals:
		result.append(goal.brief())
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
