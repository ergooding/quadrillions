## StompAbility — stamps on the ground when enemies come close, which hurts and throws all of
## them around it. BuildingPowers does this for buildings, also while they walk.
class_name StompAbility
extends Ability

## Damage to every enemy within radius, in world units from the middle of the building.
@export var damage: float = 10.0
## See AttackAbility.types.
@export var types: PackedInt32Array = []
@export var radius: float = 2.5

## Seconds between two stamps.
@export var interval: float = 4.0

## It throws the enemies around it, or null. The player's own side stays on its feet.
@export var push: Push = null

@export var color: Color = Color(0.72, 0.62, 0.48)


## The stamping of a type of building, or null.
static func of(data: EntityData) -> StompAbility:
	return data.find_ability(StompAbility) as StompAbility
