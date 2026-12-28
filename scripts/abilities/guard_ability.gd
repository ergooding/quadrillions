## GuardAbility — lets out natives to defend its settlement when anything of it is attacked. They
## stay within its territory and never join a wave: see Territories. For native buildings only.
class_name GuardAbility
extends Ability

@export var enemy: EnemyData = null
## How many come out each time.
@export var count: int = 3
## Seconds until more can come out.
@export var interval: float = 20.0
## No more come out while this many guards of the settlement are alive.
@export var most: int = 12


## The guarding of a type of native building, or null.
static func of(data: EntityData) -> GuardAbility:
	return data.find_ability(GuardAbility) as GuardAbility
