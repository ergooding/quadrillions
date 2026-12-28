## MoveAbility — walks. UnitManager does this for units and WalkingBuildings for
## buildings, both with a Mover, and a FlowField for enemies. Not for the Town Hall: enemies head for where it
## was when the navmesh was last baked.
class_name MoveAbility
extends Ability

## World units per second.
@export var speed: float = 3.5

## How much faster or slower than that each one may be. The speed is picked at random.
@export var variation: float = 0.0

## How heavy it is, next to a foot soldier with 1. An explosion throws what weighs twice as much
## half as fast. See Push. Buildings are never thrown.
@export var weight: float = 1.0


## What ground it can cross and how fast, for units. Null is everywhere alike.
@export var travel: Travel = null


## The speed of a new one.
func pick_speed() -> float:
	return randf_range(speed - variation, speed + variation) if variation > 0.0 else speed


## The movement of a type of building, unit or enemy, or null.
static func of(data: EntityData) -> MoveAbility:
	return data.find_ability(MoveAbility) as MoveAbility
