## Weapon — the attack of one building, unit or enemy during play. Whoever owns it
## chooses the target.
class_name Weapon
extends RefCounted

var ability: AttackAbility = null

## Seconds until it can attack again.
var cooldown: float = 0.0

## The bonus that counts for it: a StatBonus.Stat, or -1 for none.
var stat: int = -1


func _init(p_ability: AttackAbility, p_stat: int = -1) -> void:
	ability = p_ability
	stat = p_stat


## Damage of one attack, bonuses included.
func damage() -> float:
	return ability.damage if stat < 0 else ability.damage * Progress.factor(stat)


func tick(delta: float) -> void:
	cooldown = maxf(cooldown - delta, 0.0)


func is_ready() -> bool:
	return cooldown <= 0.0


## How far it is from one attack to the next, from 0 to 1, to draw it. An attack lands at 0.
func progress() -> float:
	return clampf(1.0 - cooldown / ability.interval, 0.0, 0.999)


## Start the wait until the next attack. Whoever owns it deals the damage.
func use() -> void:
	cooldown = ability.interval


## Hit an enemy that is at a spot, and draw the shot if it is one. rise is how far above the
## ground it is drawn from.
func attack(
		enemy: HordeUnit, from: Vector3, at: Vector3, horde: HordeManager, effects_parent: Node3D,
		rise: float = 0.5) -> void:
	use()
	horde.strike(enemy, at, damage(), ability)
	if ability.is_ranged():
		ShotBeam.fire(effects_parent, from, at, ability.shot_color, rise)
