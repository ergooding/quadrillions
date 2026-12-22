## MoveAbility — walks. UnitManager does this for units, with a Mover. Nothing
## moves buildings yet: they are part of the grid and the navmesh.
class_name MoveAbility
extends Ability

## World units per second.
@export var speed: float = 3.5


## The movement of a type of building or unit, or null.
static func of(data: EntityData) -> MoveAbility:
	return data.find_ability(MoveAbility) as MoveAbility
