## MissionGoal — base class of what a mission asks for. A mission is over when all of its
## goals are reached. Mission keeps what they are measured by.
class_name MissionGoal
extends Resource


## True if it is reached.
func is_done(_mission: Mission) -> bool:
	return false


## What is asked, and how far along it is, in a short line for the HUD.
func status(_mission: Mission) -> String:
	return ""


## The goal in words, for before the run. `shipping` is as in RunSetup.
func brief(_shipping: float = 1.0) -> String:
	return ""


## How many waves come, of which the last is the final assault, or 0 if this goal doesn't
## say.
func wave_count() -> int:
	return 0
