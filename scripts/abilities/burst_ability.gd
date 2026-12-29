## BurstAbility — goes off when it dies, and hurts the other side around it. HordeManager
## does this for enemies and UnitManager for units.
class_name BurstAbility
extends Ability

## Damage to everything of the other side within radius, in world units.
@export var damage: float = 20.0
## See AttackAbility.types.
@export var types: PackedInt32Array = []
@export var radius: float = 2.0

## It throws everybody around it, on both sides, or null.
@export var push: Push = null

## It sets fire to the ground there, where that can burn. See Fire.
@export var ignites: bool = false

## For so many seconds the ground there burns, whatever it is made of. For enemies only.
@export var burns: float = 0.0
## It also goes off as soon as it attacks something, rather than fighting.
@export var on_contact: bool = false

## It leaves so many smaller bursts behind, which go off a moment later. For units only.
@export var seeds: int = 0

@export var color: Color = Color(1.0, 0.55, 0.2)


## The bursting of a type of unit or enemy, or null.
static func of(data: EntityData) -> BurstAbility:
	return data.find_ability(BurstAbility) as BurstAbility
