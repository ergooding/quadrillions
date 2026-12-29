## LandingAbility — throws and hurts natives around it when it comes off a cliff. UnitTraits does
## this for units that climb.
class_name LandingAbility
extends Ability

const TYPES: PackedInt32Array = [ArmorAbility.Damage.CRUSH]

@export var damage: float = 10.0
## How it throws them, and how far that reaches. The player's units aren't moved.
@export var push: Push = null


## The landing of a type of unit, or null.
static func of(data: EntityData) -> LandingAbility:
	return data.find_ability(LandingAbility) as LandingAbility
