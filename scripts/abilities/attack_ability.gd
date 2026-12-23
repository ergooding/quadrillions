## AttackAbility — fights the other side. TowerSystem does this for buildings,
## UnitManager for units and HordeManager for enemies, all with a Weapon.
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

## How much further shots reach for every unit of height the target is lower, as a
## share of reach. One level of the map is 2.5 high.
@export var height_bonus: float = 0.1

## Color of its shots.
@export var shot_color: Color = Color(1.0, 0.9, 0.2)


## The attack of a type of building, unit or enemy, or null.
static func of(data: EntityData) -> AttackAbility:
	return data.find_ability(AttackAbility) as AttackAbility


func is_ranged() -> bool:
	return reach >= SHOT_RANGE


## The reach to ground that lies this much lower. Higher ground doesn't shorten it.
func reach_down(drop: float) -> float:
	return reach * (1.0 + height_bonus * maxf(drop, 0.0)) if is_ranged() else reach


## The furthest it reaches from a height. No ground is lower than 0.
func longest_reach(height: float) -> float:
	return reach_down(height)


## True if an attacker standing at a height can hit something at another spot.
func can_reach(from: Vector3, height: float, to: Vector3) -> bool:
	var distance := from.distance_to(to)
	if distance <= reach:
		return true
	if distance > longest_reach(height):
		return false
	return distance <= reach_down(height - Terrain.ground_height(to))
