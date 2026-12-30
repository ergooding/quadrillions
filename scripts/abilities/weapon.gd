## Weapon — the attack of one building, unit or enemy during play. Whoever owns it
## chooses the target.
class_name Weapon
extends RefCounted

## What a saved game has of it, besides last_target.
const SAVED: Array[StringName] = [
	&"cooldown", &"winding", &"aim", &"force", &"haste", &"in_a_row",
]

var ability: AttackAbility = null

## Seconds until it can attack again.
var cooldown: float = 0.0

## Seconds until a sweep that has begun lands, and which way it goes. has_landed is true for the
## one tick in which it does: then its owner calls HordeManager.sweep.
var winding: float = 0.0
var aim: Vector3 = Vector3.ZERO
var has_landed: bool = false

## The bonus that counts for it: a StatBonus.Stat, or -1 for none.
var stat: int = -1

## What its owner costs to keep, or null. Unpaid, it does less damage.
var upkeep: UpkeepAbility = null

## Counts what it kills, or null. Set by its owner.
var count: KillCount = null


## How many times its damage it does and how many times as fast it is, from what its owner is
## going through. See UnitTraits.
var force: float = 1.0
var haste: float = 1.0


## What it hit last, as an instance id, and how many times in a row before that.
var last_target: int = 0
var in_a_row: int = 0


func _init(p_ability: AttackAbility, p_stat: int = -1, p_upkeep: UpkeepAbility = null) -> void:
	ability = p_ability
	stat = p_stat
	upkeep = p_upkeep


## Damage of one attack, bonuses included.
func damage() -> float:
	var result := ability.damage * force * (1.0 if stat < 0 else Progress.factor(stat))
	if ability.builds_up > 0.0:
		result *= minf(1.0 + ability.builds_up * in_a_row, ability.most_built_up)
	return result * upkeep.unpaid_damage if upkeep != null and Economy.is_unpaid else result


func tick(delta: float) -> void:
	cooldown = maxf(cooldown - delta * haste, 0.0)
	has_landed = winding > 0.0 and winding <= delta
	winding = maxf(winding - delta, 0.0)


func is_ready() -> bool:
	return cooldown <= 0.0


## Seconds since the last attack, to draw it.
func since_attack() -> float:
	return ability.interval - cooldown


## Start the wait until the next attack. Whoever owns it deals the damage.
func use() -> void:
	cooldown = ability.interval


## The same against somebody or something, for an attack that builds up on one target.
func use_on(target: Object) -> void:
	use()
	var id := target.get_instance_id()
	in_a_row = in_a_row + 1 if id == last_target else 0
	last_target = id


## Begin a sweep towards a side. It can't be stopped or turned any more.
func begin_sweep(way: Vector3) -> void:
	use()
	aim = way
	winding = maxf(ability.wind_up, 0.001)


## Shoot at an enemy that is at a spot, or hit it by hand. A shot is drawn from the muzzle,
## height included. side is the line that several barrels stand along. from is the middle of
## whoever shoots, for a weapon that weakens with the distance, if that isn't the muzzle.
func attack(
		enemy: HordeUnit, at: Vector3, horde: HordeManager, shots: Shots, muzzle: Vector3,
		side: Vector3 = Vector3.ZERO, from: Vector3 = Vector3.INF) -> void:
	use()
	if ability.is_lobbed:
		shots.launch(enemy, muzzle, at, damage(), ability, count)
		return
	if ability.line > 0.0:
		var end := horde.pierce(muzzle, at, damage(), ability, count)
		shots.fire(muzzle, end, ability, side)
		return
	var others := horde.others_in_reach(muzzle, enemy, ability)
	horde.strike(enemy, at, damage(), ability, at - muzzle, count, from)
	if ability.is_ranged():
		shots.fire(muzzle, at, ability, side)
	for other: HordeUnit in others:
		var spot := other.spot_towards(muzzle)
		horde.strike(other, spot, damage(), ability, spot - muzzle, count, from)
		if ability.is_ranged():
			shots.fire(muzzle, spot, ability, side)


func save(links: SaveLinks) -> Dictionary:
	var result := SaveLinks.pick(self, SAVED)
	result["last_target"] = links.number_of_id(last_target)
	return result


func restore(saved: Dictionary, links: SaveLinks) -> void:
	SaveLinks.put(self, SAVED, saved)
	last_target = links.id_of(saved["last_target"])
