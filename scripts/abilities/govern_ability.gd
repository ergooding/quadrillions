## GovernAbility — issues decrees. Government does this, for buildings.
class_name GovernAbility
extends Ability

## Everything that can be decreed, in button order. Each says from which level on.
@export var decrees: Array[DecreeData] = []

## How many policies can be in force at once.
@export var policy_slots: int = 1

## How many different elements the player's towers can have at once. See Improvements.room_problem.
@export var element_slots: int = 0

## Decrees that need a higher level than this can't be issued yet.
@export var level: int = 1


## The government of a type of building, or null.
static func of(data: EntityData) -> GovernAbility:
	return data.find_ability(GovernAbility) as GovernAbility
