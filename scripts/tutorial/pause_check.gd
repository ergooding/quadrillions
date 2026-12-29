## PauseCheck — time stands still because the player paused it.
class_name PauseCheck
extends TutorialCheck


func is_done(tutorial: Tutorial) -> bool:
	return tutorial.is_paused_by_player()
