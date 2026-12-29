## TutorialCheck — base class of how a step of the tutorial notices that the player has done
## what it asks for. Checks only look at how things stand, so that something done early counts.
class_name TutorialCheck
extends Resource


## True if it is done.
func is_done(_tutorial: Tutorial) -> bool:
	return false


## True if the player has done their part, and it only takes time now.
func is_underway(_tutorial: Tutorial) -> bool:
	return false


## How far along it is, such as "2/3", or "" if there is nothing to count.
func progress(_tutorial: Tutorial) -> String:
	return ""
