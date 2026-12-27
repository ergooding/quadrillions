## BroodAbility — lets out others when it dies. HordeManager does this, for enemies only.
class_name BroodAbility
extends Ability

@export var enemy: EnemyData = null
@export var count: int = 4


## The brood of a type of enemy, or null.
static func of(data: EntityData) -> BroodAbility:
	return data.find_ability(BroodAbility) as BroodAbility
