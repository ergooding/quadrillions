## FellableAbility — units with a FellAbility can clear it away. For scattered things
## only: Forestry hands out the work.
class_name FellableAbility
extends Ability

## Seconds of work it takes one woodcutter to clear a cell.
@export var work: float = 4.0

## What a cell yields, as resource id -> amount.
@export var yields: Dictionary = {}


## How a type of scattered thing is cleared, or null if it can't be.
static func of(data: EntityData) -> FellableAbility:
	return data.find_ability(FellableAbility) as FellableAbility
