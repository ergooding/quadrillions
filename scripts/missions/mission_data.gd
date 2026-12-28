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

## What the faction pays for it, as resource id -> amount in orbit.
@export var reward: Dictionary = {}


func brief() -> String:
	return " ".join(goals.map(func(goal: MissionGoal) -> String: return goal.brief()))


## See WavePlan.count.
func wave_count() -> int:
	return goals.reduce(
		func(most: int, goal: MissionGoal) -> int: return maxi(most, goal.wave_count()), 0)
