## BlockAbility — nobody gets past it. Terrain closes the cells of scattered things that have
## it, and nothing can be built there. Buildings always block and don't need it.
##
## A unit with it closes the natives' way where it stands, like a wall, and opens it again by
## walking off: see UnitManager and BuildGrid.take_stand. The settings are for units only.
class_name BlockAbility
extends Ability

## A unit stands in a line of this many cells, one deep. In a narrower gap the line is shorter.
@export var line_length: int = 1

## It stands in a square of line_length cells instead, for things as wide as that.
@export var is_square: bool = false

## Seconds from its arrival until it closes the way.
@export var settle_time: float = 2.0


## It leaves its place for whoever comes near, unless it is told to hold it, and closes the way again
## when it is back.
@export var chases: bool = false

## So many natives of a wave attack it before the others go around it. See Holding.
@export var holds: int = 0

## It only closes the way while the player has it form a shield wall, and slips past others the
## rest of the time. See PlayerUnit.is_walled.
@export var is_on_order: bool = false

## So many stand side by side before others make a second rank behind them, if there is room.
@export var abreast: int = 1

## The share of its speed that is left to it in a shield wall.
@export var wall_pace: float = 1.0


## In a shield wall, a blow on one of them is split evenly among all who are locked into it.
@export var shares_blows: bool = false


## How many cells it closes in the open.
func cell_count() -> int:
	return line_length * line_length if is_square else line_length


## The blocking of a type of unit or scattered thing, or null.
static func of(data: EntityData) -> BlockAbility:
	return data.find_ability(BlockAbility) as BlockAbility
