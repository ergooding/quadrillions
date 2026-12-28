## RiseAbility — gets up again the first time it is killed. UnitTraits does this for units.
class_name RiseAbility
extends Ability

## With this share of its health.
@export_range(0.0, 1.0) var share: float = 0.5


## The rising of a type of unit, or null.
static func of(data: EntityData) -> RiseAbility:
	return data.find_ability(RiseAbility) as RiseAbility
