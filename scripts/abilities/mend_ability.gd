## MendAbility — heals its own side around it, itself included. HordeManager does this for
## enemies, UnitManager for units, and BuildingPowers for buildings. A building also mends the
## buildings around it.
class_name MendAbility
extends Ability

## Health given to everyone within radius, in world units, every interval, in seconds.
@export var amount: float = 2.0
@export var radius: float = 4.0
@export var interval: float = 2.0

## In a squad everybody who stands gets that much. For each who fell it gives this share of it,
## so that they are back sooner. For units only, as is the next one.
@export var for_fallen: float = 0.0

## Health given to buildings within radius, every interval.
@export var buildings: float = 0.0


## The healing of a type of building, unit or enemy, or null.
static func of(data: EntityData) -> MendAbility:
	return data.find_ability(MendAbility) as MendAbility
