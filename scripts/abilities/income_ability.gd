## IncomeAbility — brings in resources by itself. Economy pays them out.
class_name IncomeAbility
extends Ability

## What it brings in every interval, as resource id -> amount.
@export var amounts: Dictionary = {}

## Seconds between deliveries.
@export var interval: float = 5.0

## Every further building of the same type brings in this share of what the one before does.
@export var falloff: float = 1.0


## The income of a type of building, or null.
static func of(data: EntityData) -> IncomeAbility:
	return data.find_ability(IncomeAbility) as IncomeAbility
