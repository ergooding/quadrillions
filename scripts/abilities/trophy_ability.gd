## TrophyAbility — grows with every building of the locals that it brings down, until it dies. For
## units. UnitTraits does the work, and KillCount counts the buildings.
class_name TrophyAbility
extends Ability

## The share of its damage and of its health that each one adds, and the most that all can.
@export var each: float = 0.1
@export var most: float = 0.5


## The trophies of a type of unit, or null.
static func of(data: EntityData) -> TrophyAbility:
	return data.find_ability(TrophyAbility) as TrophyAbility


## The share that so many add.
func share_for(wrecked: int) -> float:
	return minf(each * wrecked, most)
