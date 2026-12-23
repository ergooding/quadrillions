## BuildAbility — constructs buildings. Construction hands out the work, to units
## only.
class_name BuildAbility
extends Ability

## Seconds of building work done per second. Several workers on one building add up.
@export var power: float = 1.0

## How close it must get to the edge of a building to work on it, in world units.
## At 1.5 it can reach over one wall, but not over two.
@export var reach: float = 1.5


## The building skill of a type of unit, or null.
static func of(data: EntityData) -> BuildAbility:
	return data.find_ability(BuildAbility) as BuildAbility
