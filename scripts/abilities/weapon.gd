## Weapon — the attack of one building, unit or enemy during play. Whoever owns it
## chooses the target.
class_name Weapon
extends WeaponCore

## What a saved game has of it, besides last_target.
const SAVED: Array[StringName] = [
	&"cooldown", &"winding", &"aim", &"force", &"haste", &"in_a_row",
	&"used_at", &"stored", &"shots_fired",
]

# In WeaponCore, which also has tick and is_ready:
#
# cooldown    seconds until it can attack again
# winding     seconds until a sweep that has begun lands
# has_landed  true for the one tick in which it does: then its owner calls HordeManager.sweep
# haste       how many times as fast it is, from what its owner is going through. See UnitTraits
# interval, wind_up  repeat what the ability says

var ability: AttackAbility = null:
	set(value):
		ability = value
		if value != null:
			interval = value.interval
			wind_up = value.wind_up

## Which way a sweep that has begun goes.
var aim: Vector3 = Vector3.ZERO

## The bonus that counts for it: a StatBonus.Stat, or -1 for none.
var stat: int = -1

## What its owner costs to keep, or null. Unpaid, it does less damage.
var upkeep: UpkeepAbility = null

## Counts what it kills, or null. Set by its owner.
var count: KillCount = null


## How many times its damage it does, from what its owner is going through. See UnitTraits.
var force: float = 1.0


## What it hit last, as an instance id, and how many times in a row before that.
var last_target: int = 0
var in_a_row: int = 0

## When it was last used, and whether it has rested since for as long as AttackAbility.rested_after
## says. TowerSystem keeps the time.
var used_at: float = -1000.0
var is_rested: bool = false
## The share that is added to its next sweep. See AttackAbility.hoards.
var stored: float = 0.0
## For AttackAbility.brings_every.
var shots_fired: int = 0


func _init(p_ability: AttackAbility, p_stat: int = -1, p_upkeep: UpkeepAbility = null) -> void:
	ability = p_ability
	stat = p_stat
	upkeep = p_upkeep


## Damage of one attack, bonuses included.
func damage() -> float:
	var result := ability.damage * force * (1.0 if stat < 0 else Progress.factor(stat))
	if ability.builds_up > 0.0:
		result *= minf(1.0 + ability.builds_up * in_a_row, ability.most_built_up)
	if is_rested:
		result *= ability.rested_force
	result *= (1.0 + tally()) * (1.0 + stored)
	if count != null and count.is_tower and Progress.creed.is_offering():
		result *= 1.0 + Progress.creed.offering_damage
	return result * upkeep.unpaid_damage if upkeep != null and Economy.is_unpaid else result


## The share that it does more for what it has killed.
func tally() -> float:
	if ability.tally_every <= 0 or count == null:
		return 0.0
	return minf(count.kills / ability.tally_every * ability.tally_damage, ability.tally_most)


## Another native has died close enough to count for the next sweep.
func hoard() -> void:
	stored = minf(stored + ability.hoards, ability.hoard_most)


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
		shots_fired += 1
		if ability.brings_every > 0 and shots_fired % ability.brings_every == 0:
			var turn := randf() * TAU
			for i: int in range(ability.brings):
				var out := Vector3.RIGHT.rotated(Vector3.UP, turn + i * TAU / ability.brings)
				shots.launch(
					null, muzzle, at + out * ability.brings_apart, damage(), ability, count)
		return
	if ability.line > 0.0:
		var end := horde.pierce(muzzle, at, damage(), ability, count)
		shots.fire(muzzle, end, ability, side)
		return
	var others := horde.others_in_reach(muzzle, enemy, ability)
	horde.strike(enemy, at, damage(), ability, at - muzzle, count, from)
	if ability.is_ranged():
		shots.fire(muzzle, at - enemy.facing * enemy.backed, ability, side)
	elif ability.impact_look() != null:
		horde.show_blow(enemy, at, at - muzzle, ability, muzzle.y)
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
