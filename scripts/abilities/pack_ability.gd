## PackAbility — stronger beside others of its type. UnitTraits does this for units.
class_name PackAbility
extends Ability

## So much more damage for each of them within radius, as a share, for at most so many.
@export var damage: float = 0.15
@export var radius: float = 5.0
@export var most: int = 5


## The pack of a type of unit, or null.
static func of(data: EntityData) -> PackAbility:
	return data.find_ability(PackAbility) as PackAbility
