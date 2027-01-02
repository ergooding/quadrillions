## Weapon — the attack of one building, unit or enemy during play. Whoever owns it
## chooses the target.
class_name Weapon
extends WeaponCore

## What a saved game has of it, besides last_target.
const SAVED: Array[StringName] = [
	&"cooldown", &"winding", &"aim", &"force", &"haste", &"in_a_row",
	&"used_at", &"stored", &"shots_fired", &"rounds_fired",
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
			_plain = null
			if value.imbued_every > 1 and not value.elements.is_empty():
				_plain = value.duplicate()
				_plain.elements = []
				_plain.ignites = 0.0

## Which way a sweep that has begun goes, or a salvo with a cone.
var aim: Vector3 = Vector3.ZERO

## The bonus that counts for it: a StatBonus.Stat, or -1 for none.
var stat: int = -1

## What its owner costs to keep, or null. Unpaid, it does less damage.
var upkeep: UpkeepAbility = null

## True for a tower, which does less damage while there is too little intelligence. See Economy.wits.
var thinks: bool = false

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
## For AttackAbility.brings_every and imbued_every.
var shots_fired: int = 0
## How much of its AttackAbility.rounds is used up. 0 is full.
var rounds_fired: int = 0

## Where each of its barrels ends and how many seconds apart they go off, if they do so one after the
## other, or empty. Only for the look. Set by its owner before attack. See ShotLook.in_turn.
var barrels: PackedVector3Array = []
var barrel_gap: float = 0.0

const TICK: float = 1.0 / 60.0
## What rounding the time between two rounds to whole ticks has left over. Without it, fast ones would
## all be slower than they should.
var _owed: float = 0.0
## The same attack without its elements, for imbued_every, or null.
var _plain: AttackAbility = null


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
	if thinks:
		result *= Economy.wits()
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
	if ability.rounds <= 0:
		cooldown = ability.interval
		return
	rounds_fired += 1
	if rounds_fired >= ability.rounds:
		rounds_fired = 0
		_owed = 0.0
		cooldown = ability.reload
		return
	var wait := ability.interval + _owed
	var whole := maxf(roundf(wait / TICK), 1.0) * TICK
	_owed = wait - whole
	cooldown = whole - TICK * 0.5


## True from the last of its rounds until it is loaded again.
func is_reloading() -> bool:
	return ability.rounds > 0 and rounds_fired == 0 and cooldown > 0.0


## Nobody was there to shoot at for so long that it is full again.
func rest() -> void:
	rounds_fired = 0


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
## muzzles has one for each shot of a salvo, if they don't all come from the same.
func attack(
		enemy: HordeUnit, at: Vector3, horde: HordeManager, shots: Shots, muzzle: Vector3,
		side: Vector3 = Vector3.ZERO, from: Vector3 = Vector3.INF,
		muzzles: PackedVector3Array = []) -> void:
	# Its sound is that of several rounds.
	var is_heard := ability.look == null or rounds_fired % ability.look.heard_every == 0
	use()
	var using := ability
	if _plain != null:
		if shots_fired % ability.imbued_every != 0:
			using = _plain
		shots_fired += 1
	if using.is_lobbed:
		shots.launch(enemy, muzzle, at, damage(), using, count, using.stray())
		shots_fired += 1
		if ability.brings_every > 0 and shots_fired % ability.brings_every == 0:
			var turn := randf() * TAU
			for i: int in range(ability.brings):
				var out := Vector3.RIGHT.rotated(Vector3.UP, turn + i * TAU / ability.brings)
				shots.launch(
					null, muzzle, at + out * ability.brings_apart, damage(), using, count,
					using.stray())
		return
	if ability.line > 0.0:
		var end := horde.pierce(muzzle, at, damage(), using, count)
		shots.fire(muzzle, end, using, side)
		return
	var eye := muzzle if from == Vector3.INF else from
	var others := (horde.others_in_reach(muzzle, enemy, using) if using.cone <= 0.0
		else horde.others_in_cone(eye, enemy, using))
	var aimed_at := enemy
	enemy = whom_it_hits(aimed_at, at, horde, using, eye)
	if enemy == null:
		at = _beside(at)
	else:
		if enemy != aimed_at:
			at = enemy.spot_towards(muzzle)
		horde.strike(enemy, at, damage(), using, at - muzzle, count, from)
	if using.goes_through > 0.0 and enemy != null:
		var end := horde.go_through(enemy, eye, at, damage(), using, count)
		if end != at:   # it is drawn as far as it flies
			at = end
			enemy = null
	var hit := at if enemy == null else at - enemy.facing * enemy.backed
	if using.is_ranged() and not barrels.is_empty():
		shots.fire_in_turn(barrels, barrel_gap, hit, using, is_heard)
	elif using.is_ranged():
		shots.fire(
			muzzle, hit, using, side, Shots.HIT_HEIGHT, is_heard)
	elif using.impact_look() != null:
		horde.show_blow(enemy, at, at - muzzle, using, muzzle.y)
	for i: int in range(others.size()):
		var other := others[i]
		var spot := other.spot_towards(muzzle)
		if other.state != HordeUnit.State.DEAD:   # hit before by the same salvo
			var hits := whom_it_hits(other, spot, horde, using, eye)
			if hits == null:
				spot = _beside(spot)
			else:
				if hits != other:
					spot = hits.spot_towards(muzzle)
				horde.strike(hits, spot, damage(), using, spot - muzzle, count, from)
		if using.is_ranged():
			shots.fire(
				muzzle if muzzles.is_empty() else muzzles[(i + 1) % muzzles.size()], spot, using,
				side, Shots.HIT_HEIGHT, is_heard and muzzles.is_empty())
	if is_reloading():
		shots.reload(muzzle, ability)


## Whom a shot at somebody hits: them, or if it misses, anybody else close to them, or null. from is
## where whoever shoots stands. A splash always comes down where it was aimed, and HordeManager
## decides for everybody in it.
static func whom_it_hits(
		enemy: HordeUnit, at: Vector3, horde: HordeManager, attack: AttackAbility,
		from: Vector3) -> HordeUnit:
	if not attack.may_miss() or attack.splash > 0.0 or enemy.is_building() or (
		randf() < attack.chance_at(from, at)
	):
		return enemy
	var height := Terrain.ground_height(from)
	var near := horde.index.within(at, AttackAbility.MISS_WIDTH).filter(
		func(other: HordeUnit) -> bool: return (
			other != enemy and other.state != HordeUnit.State.DEAD and not other.is_building()
			and attack.can_reach(from, height, other.spot_towards(from))))
	return null if near.is_empty() else near.pick_random()


## Where a shot goes that hits nobody.
static func _beside(at: Vector3) -> Vector3:
	return at + Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(
		0.5, AttackAbility.MISS_WIDTH)


func save(links: SaveLinks) -> Dictionary:
	var result := SaveLinks.pick(self, SAVED)
	result["last_target"] = links.number_of_id(last_target)
	return result


func restore(saved: Dictionary, links: SaveLinks) -> void:
	SaveLinks.put(self, SAVED, saved)
	last_target = links.id_of(saved["last_target"])
