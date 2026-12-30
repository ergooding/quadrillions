## DigInAbility — a unit with it can dig in together with others, and is harder to hurt and
## shoots further from then on. For units; UnitManager does the work, and DigInPlanner picks
## the places. All units share the settings in res://resources/parts/dig_in.tres.
class_name DigInAbility
extends Ability

## Seconds from when a unit is in its place until it is dug in, and until it can walk again.
@export var dig_time: float = 10.0
@export var pack_time: float = 5.0

## What is left of a hit on a unit that is dug in, from 0 to 1.
@export var damage_taken: float = 0.6

## Digging in never makes a unit last longer than this share of the full health of this
## building, which is the wall: walls must be stronger than units.
@export var weaker_than: BuildingData = null
@export var most_share: float = 0.95

## How many times as far shots reach.
@export var reach_factor: float = 1.2

## How enemies are drawn to units that dig in, like BuildingData.target_distance.
@export var target_distance: float = 30.0


## The digging in of a type of unit, or null.
static func of(data: EntityData) -> DigInAbility:
	return data.find_ability(DigInAbility) as DigInAbility


## What is left of a hit on a unit with so much health at most.
func damage_share(max_health: float) -> float:
	if weaker_than == null:
		return damage_taken
	return clampf(max_health / (weaker_than.full_health() * most_share), damage_taken, 1.0)


## An attack as it is while dug in. Only shots reach further.
func improved(attack: AttackAbility) -> AttackAbility:
	if attack == null or not attack.is_ranged():
		return attack
	var result: AttackAbility = attack.duplicate()
	result.reach *= reach_factor
	result.full_reach *= reach_factor
	return result
