## LootChoice — one of the possible extra drops of an enemy type.
class_name LootChoice
extends Resource

## Resource id -> amount.
@export var amounts: Dictionary = {}

## How likely it is compared to the other choices.
@export var weight: float = 1.0
