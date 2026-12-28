## AuraAbility — natives around it suffer from it all the time, without being hit. UnitTraits
## does this for units.
class_name AuraAbility
extends Ability

## In world units, from its edge.
@export var radius: float = 3.0
@export var effect: HitEffect = null


## The aura of a type of unit, or null.
static func of(data: EntityData) -> AuraAbility:
	return data.find_ability(AuraAbility) as AuraAbility
