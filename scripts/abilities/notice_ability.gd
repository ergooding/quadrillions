## NoticeAbility — natives notice it from further away than others, or only from close by.
## Territories and Holding ask PlayerUnit.noticed.
class_name NoticeAbility
extends Ability

## How many times as far as others they notice it from. Below 1 it can sneak past, also within
## a territory. Above 1 it calls: it wakes a territory from outside.
@export var distance: float = 1.0
## How many times as long natives of a territory go on after it once they lost it.
@export var patience: float = 1.0


## How a type of unit is noticed, or null for like any other.
static func of(data: EntityData) -> NoticeAbility:
	return data.find_ability(NoticeAbility) as NoticeAbility
