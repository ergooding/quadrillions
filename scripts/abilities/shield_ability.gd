## ShieldAbility — covers others of its side who are close to it against direct shots. What comes
## down from above, explodes or is done by hand gets through. HordeManager does this for enemies.
class_name ShieldAbility
extends Ability

## The share of the damage that it takes off, from 0 to 1. Several who cover the same one add up,
## but never to more than MOST.
@export_range(0.0, 1.0) var share: float = 0.1

## In world units.
@export var radius: float = 2.5

## It only covers those who are behind it.
@export var is_behind_only: bool = false

const MOST: float = 0.6


## The shield of a type of enemy, or null.
static func of(data: EntityData) -> ShieldAbility:
	return data.find_ability(ShieldAbility) as ShieldAbility


## True if shields help against an attack.
static func stops(attack: AttackAbility) -> bool:
	return attack != null and attack.is_ranged() and not attack.is_lobbed and attack.push == null


## True if one who stands at a spot and looks towards a side covers another spot.
func covers(from: Vector3, facing: Vector3, spot: Vector3) -> bool:
	var out := spot - from
	out.y = 0.0
	return out.length_squared() <= radius * radius and (not is_behind_only or out.dot(facing) < 0.0)
