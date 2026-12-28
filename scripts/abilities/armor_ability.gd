## ArmorAbility — takes some of the force out of every hit. AttackAbility.damage_to counts it
## in, for enemies, the player's units and buildings. Many light shots suffer more from it than a few
## heavy ones.
class_name ArmorAbility
extends Ability

## Taken off the damage of every hit, but never more than MOST of it.
@export var amount: float = 1.0

## More of it while a unit stands and closes the way.
@export var standing: float = 0.0

const MOST: float = 0.8


## The armor of a type of building, unit or enemy, or null.
static func of(data: EntityData) -> ArmorAbility:
	return data.find_ability(ArmorAbility) as ArmorAbility
