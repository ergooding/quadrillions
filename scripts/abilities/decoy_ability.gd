## DecoyAbility — leaves a double of itself behind when it is hit, which natives fight instead.
## UnitTraits does this for units.
class_name DecoyAbility
extends Ability

## Seconds that the double lasts, and until it can leave the next one.
@export var lasts: float = 8.0
@export var interval: float = 20.0


## The double of a type of unit, or null.
static func of(data: EntityData) -> DecoyAbility:
	return data.find_ability(DecoyAbility) as DecoyAbility
