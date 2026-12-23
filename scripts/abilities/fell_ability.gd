## FellAbility — clears things with a FellableAbility. Forestry hands out the work, to units only.
class_name FellAbility
extends Ability

## Seconds of work done per second. How much a cell takes is in FellableAbility.
@export var power: float = 1.0

## How close it must get to the edge of a cell to work on it, in world units.
@export var reach: float = 1.0


## The felling skill of a type of unit, or null.
static func of(data: EntityData) -> FellAbility:
	return data.find_ability(FellAbility) as FellAbility
