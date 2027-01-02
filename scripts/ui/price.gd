## Price — everything something asks for: what is paid now, the supplies and time it takes, and
## what it costs to keep. PriceRow, ConsoleButton and the top bar show it, all from the same
## numbers that are charged.
class_name Price
extends RefCounted

## What is paid at once, as resource id -> amount.
var cost: Dictionary = {}
## Supplies it takes up while it lives.
var population: int = 0
## Intelligence it takes up while it stands.
var intelligence: int = 0
## Seconds until it is there, or 0 if that isn't known.
var time: float = 0.0
## What it costs to keep, as resource id -> amount per minute.
var upkeep: Dictionary = {}


static func create(p_cost: Dictionary, p_time: float = 0.0) -> Price:
	var result := Price.new()
	result.cost = p_cost
	result.time = p_time
	return result


## The price of a building, unit or technology.
static func of(data: EntityData) -> Price:
	var result := Price.create(data.cost)
	if data is UnitData:
		result.population = (data as UnitData).population
		result.time = (data as UnitData).train_time
	elif data is BuildingData:
		result.intelligence = (data as BuildingData).intelligence
	elif data is TechData:
		result.time = (data as TechData).research_time
	var keeping := UpkeepAbility.of(data)
	if keeping != null:
		result.upkeep = keeping.per_minute
	return result


func is_empty() -> bool:
	return cost.is_empty() and population == 0 and intelligence == 0 and time <= 0.0 and upkeep.is_empty()


## The resources to pay, in the order in which they are always shown.
func resources() -> Array[String]:
	var result: Array[String] = []
	for type: String in Economy.NAMES:
		if cost.get(type, 0) > 0:
			result.append(type)
	return result


## True if the player doesn't have enough of a resource for it.
func is_short_of(type: String) -> bool:
	if type == Economy.SUPPLIES:
		return population > 0 and not Economy.can_support(population)
	if type == Economy.INTELLIGENCE:
		return not Economy.can_think_for(intelligence)
	return not Economy.can_afford({type: cost.get(type, 0)})


## Changes whenever it should be drawn differently.
func signature() -> String:
	var parts := PackedStringArray([str(cost), str(population), str(intelligence), str(time), str(upkeep)])
	for type: String in Economy.NAMES:
		parts.append("1" if is_short_of(type) else "0")
	return "|".join(parts)
