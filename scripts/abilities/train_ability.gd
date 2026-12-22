## TrainAbility — trains units. Training keeps the queue and the rally flag.
class_name TrainAbility
extends Ability

## Units that can be trained here, in button order.
@export var units: Array[UnitData] = []


## The training of a type of building, or null.
static func of(data: EntityData) -> TrainAbility:
	return data.find_ability(TrainAbility) as TrainAbility
