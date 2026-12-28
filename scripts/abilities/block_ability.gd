## BlockAbility — nobody gets past it. Terrain closes the cells of scattered things that have
## it, and nothing can be built there. Buildings always block and don't need it.
##
## A unit with it closes the natives' way where it stands, like a wall, and opens it again by
## walking off: see UnitManager and BuildGrid.take_stand. The settings are for units only.
class_name BlockAbility
extends Ability

## A unit stands in a line of this many cells, one deep. In a narrower gap the line is shorter.
@export var line_length: int = 1

## Seconds from its arrival until it closes the way.
@export var settle_time: float = 2.0


## The blocking of a type of unit or scattered thing, or null.
static func of(data: EntityData) -> BlockAbility:
	return data.find_ability(BlockAbility) as BlockAbility
