## SettlementCheck — a settlement of the natives has been found, or destroyed.
class_name SettlementCheck
extends TutorialCheck

@export var must_be_destroyed: bool = false


func is_done(tutorial: Tutorial) -> bool:
	return tutorial.map.settlements.any(func(settlement: Settlement) -> bool:
		return settlement.is_destroyed if must_be_destroyed else settlement.is_revealed)
