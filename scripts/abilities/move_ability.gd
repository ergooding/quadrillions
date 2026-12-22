## MoveAbility — walks. UnitManager does this for units and WalkingBuildings for
## buildings, both with a Mover. Not for the Town Hall: zombies head for where it
## was when the navmesh was last baked.
class_name MoveAbility
extends Ability

## World units per second.
@export var speed: float = 3.5


## The movement of a type of building or unit, or null.
static func of(data: EntityData) -> MoveAbility:
	return data.find_ability(MoveAbility) as MoveAbility
