## LeechAbility — heals from what it kills. UnitTraits does this for units.
class_name LeechAbility
extends Ability

## It gets this share of the full health of whatever it kills.
@export var share: float = 0.5


## The leeching of a type of unit, or null.
static func of(data: EntityData) -> LeechAbility:
	return data.find_ability(LeechAbility) as LeechAbility
