## MendAbility — heals its own side around it, itself included. HordeManager does this for
## enemies and UnitManager for units.
class_name MendAbility
extends Ability

## Health given to everyone within radius, in world units, every interval, in seconds.
@export var amount: float = 2.0
@export var radius: float = 4.0
@export var interval: float = 2.0


## The healing of a type of unit or enemy, or null.
static func of(data: EntityData) -> MendAbility:
	return data.find_ability(MendAbility) as MendAbility
