## ProjectGoal — finish the project at the end of a branch of the tech tree, no matter which.
## Starting one brings on the final assault.
class_name ProjectGoal
extends MissionGoal

## The final assault has to be beaten as well.
@export var beat_assault: bool = false


func is_done(mission: Mission) -> bool:
	return mission.has_project and (mission.is_assault_beaten or not beat_assault)


func status(mission: Mission) -> String:
	if mission.has_project:
		return "Beat the final assault"
	var progress := mission.research.project_progress()
	if progress < 0.0:
		return "Finish a project at a Laboratory"
	return "Project: %d%% done. Hold out!" % floori(progress * 100.0)


func brief() -> String:
	return (
		"Finish the project at the end of any branch of the tech tree. The natives answer"
		+ " it with an assault from every side%s." % (", which must be beaten" if beat_assault else "")
	)
