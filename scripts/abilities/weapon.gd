## Weapon — the attack of one building, unit or enemy during play. Whoever owns it
## chooses the target.
class_name Weapon
extends RefCounted

var ability: AttackAbility = null

## Seconds until it can attack again.
var cooldown: float = 0.0


func _init(p_ability: AttackAbility) -> void:
	ability = p_ability


func tick(delta: float) -> void:
	cooldown = maxf(cooldown - delta, 0.0)


func is_ready() -> bool:
	return cooldown <= 0.0


## Start the wait until the next attack. Whoever owns it deals the damage.
func use() -> void:
	cooldown = ability.interval


## Hit an enemy that is at a spot, and draw the shot if it is one.
func attack(enemy: HordeUnit, from: Vector3, at: Vector3, horde: HordeManager, effects_parent: Node3D) -> void:
	use()
	horde.damage_unit(enemy, ability.damage)
	if ability.is_ranged():
		ShotBeam.fire(effects_parent, from, at, ability.shot_color)
