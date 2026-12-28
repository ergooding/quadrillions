## CrewAbility — a crew that gets out when it is destroyed. HordeManager does this, for enemies only.
class_name CrewAbility
extends Ability

@export var enemy: EnemyData = null
@export var count: int = 4


## The crew of a type of enemy, or null.
static func of(data: EntityData) -> CrewAbility:
	return data.find_ability(CrewAbility) as CrewAbility
