## ExtractAbility — collects a resource from what has a DepositAbility around it. Economy
## divides the deposits and pays out what they yield.
class_name ExtractAbility
extends Ability

## Resource it collects: "stone" or "timber".
@export var resource: String = ""

## How many cells beyond its footprint it can collect from.
@export var reach: int = 2

## Amount collected per deposit cell every interval.
@export var per_cell: int = 1

## Seconds between deliveries.
@export var interval: float = 10.0


## The extraction of a type of building, or null.
static func of(data: EntityData) -> ExtractAbility:
	return data.find_ability(ExtractAbility) as ExtractAbility
