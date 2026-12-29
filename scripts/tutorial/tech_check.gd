## TechCheck — a technology that has been researched.
class_name TechCheck
extends TutorialCheck

@export var tech: TechData = null


func is_done(_tutorial: Tutorial) -> bool:
	return Progress.knows(tech.id)


func is_underway(tutorial: Tutorial) -> bool:
	return tutorial.research.is_researching(tech)
