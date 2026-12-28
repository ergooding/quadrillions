## FindAbility — holds resources that any of the player's units can take, once. For scattered
## things only: Finds does the work, and Terrain clears the thing away.
class_name FindAbility
extends Ability

## What it gives, as resource id -> amount.
@export var yields: Dictionary = {}

## Seconds that somebody has to stay beside it, and how close, in cells from its middle.
@export var take_time: float = 4.0
@export var reach: float = 1.6


## What there is to take from a type of scattered thing, or null.
static func of(data: EntityData) -> FindAbility:
	return data.find_ability(FindAbility) as FindAbility
