## FrenzyAbility — attacks faster the more it is hurt. UnitTraits does this for units.
class_name FrenzyAbility
extends Ability

## So much faster with no health left, as a share. Half of that with half its health.
@export var faster: float = 1.0


## The frenzy of a type of unit, or null.
static func of(data: EntityData) -> FrenzyAbility:
	return data.find_ability(FrenzyAbility) as FrenzyAbility
