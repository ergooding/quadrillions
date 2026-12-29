## TrainAbility — trains units. Training keeps the queue and the rally flag.
class_name TrainAbility
extends Ability

## Units that can be trained here, in button order.
@export var units: Array[UnitData] = []

## How many units can wait in its queue, the one in training included.
@export var queue_size: int = 5

## Pages that hold the buttons of some of these units, for a building with too many to show at
## once. Whoever is on one has no button beside them.
@export var pages: Array[ActionPage] = []


## The buttons to train them.
func buttons() -> Array[EntityData]:
	var result: Array[EntityData] = []
	for unit: UnitData in units:
		if not pages.any(func(page: ActionPage) -> bool: return unit in page.entries):
			result.append(unit)
	result.append_array(pages)
	return result


## The training of a type of building, or null.
static func of(data: EntityData) -> TrainAbility:
	return data.find_ability(TrainAbility) as TrainAbility
