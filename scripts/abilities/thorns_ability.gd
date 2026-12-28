## ThornsAbility — hurts whoever hits it hand to hand. HordeManager does this for the player's
## units.
class_name ThornsAbility
extends Ability

## Damage to the attacker for every hit.
@export var damage: float = 3.0


## The thorns of a type of unit, or null.
static func of(data: EntityData) -> ThornsAbility:
	return data.find_ability(ThornsAbility) as ThornsAbility
