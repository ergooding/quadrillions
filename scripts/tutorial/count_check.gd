## CountCheck — base class for having so many of something.
class_name CountCheck
extends TutorialCheck

@export var amount: int = 1


func is_done(tutorial: Tutorial) -> bool:
	return count(tutorial) >= amount


func is_underway(tutorial: Tutorial) -> bool:
	return count(tutorial) + count_underway(tutorial) >= amount


func progress(tutorial: Tutorial) -> String:
	return "%d/%d" % [mini(count(tutorial), amount), amount] if amount > 1 else ""


func count(_tutorial: Tutorial) -> int:
	return 0


## How many are being built or trained.
func count_underway(_tutorial: Tutorial) -> int:
	return 0
