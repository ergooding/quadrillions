## SurviveGoal — get through a number of waves, of which the last is the final assault.
class_name SurviveGoal
extends MissionGoal

@export var waves: int = 8


func is_done(mission: Mission) -> bool:
	return mission.is_last_wave_beaten


func status(mission: Mission) -> String:
	return "Hold out: wave %d of %d" % [mission.current_wave(), waves]


func brief(_shipping: float = 1.0) -> String:
	return "Hold out against %d waves. The last one is an assault from every side." % waves


func wave_count() -> int:
	return waves
