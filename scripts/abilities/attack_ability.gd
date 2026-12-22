## AttackAbility — fights enemies. TowerSystem does this for buildings and
## UnitManager for units, both with a Weapon.
class_name AttackAbility
extends Ability

## Attacks that reach this far are drawn as shots.
const SHOT_RANGE: float = 2.0

## Damage dealt per attack, and seconds between attacks.
@export var damage: float = 5.0
@export var interval: float = 1.0

## How close an enemy must be to be hit, in world units. Below about 1.5 it can't
## reach over a wall.
@export var reach: float = 1.1

## Color of its shots.
@export var shot_color: Color = Color(1.0, 0.9, 0.2)


## The attack of a type of building or unit, or null.
static func of(data: EntityData) -> AttackAbility:
	return data.find_ability(AttackAbility) as AttackAbility


func is_ranged() -> bool:
	return reach >= SHOT_RANGE
