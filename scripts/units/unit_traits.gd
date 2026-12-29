## UnitTraits — what units do by themselves besides fighting: auras, packs, frenzy, doubles,
## getting up again, landing and leaving bursts behind. UnitManager owns it and asks it, so that
## it doesn't have to know these parts.
class_name UnitTraits
extends RefCounted

## Bursts left behind go off after so many seconds, this far away as a share of the radius of
## the first, and are this much smaller and weaker.
const SEED_TIME := Vector2(0.4, 1.4)
const SEED_DISTANCE: float = 1.3
const SEED_SIZE: float = 0.6
const SEED_DAMAGE: float = 0.4


## A small burst that is about to go off.
class Seed:
	var at: Vector3
	var ability: BurstAbility
	var left: float


var _manager: UnitManager = null
var _horde: HordeManager = null
var _seeds: Array[Seed] = []


func _init(manager: UnitManager, horde: HordeManager) -> void:
	_manager = manager
	_horde = horde


## Once per frame.
func update(delta: float) -> void:
	for burst: Seed in _seeds:
		burst.left -= delta
		if burst.left <= 0.0:
			_horde.burst.emit(burst.at, burst.ability.radius * SEED_SIZE, burst.ability.color)
			_horde.blast(burst.at, burst.ability.radius * SEED_SIZE, (
				burst.ability.damage * SEED_DAMAGE * Progress.factor(StatBonus.Stat.UNIT_DAMAGE)),
				burst.ability.types)
	_seeds = _seeds.filter(func(burst: Seed) -> bool: return burst.left > 0.0)


## Once per frame for every unit.
func tick(unit: PlayerUnit, delta: float) -> void:
	unit.decoy_left = maxf(unit.decoy_left - delta, 0.0)
	if unit.is_double:
		unit.fades_in -= delta
		if unit.fades_in <= 0.0:
			unit.hp = 0.0
			return
	var was_climbing := unit.was_climbing
	unit.was_climbing = unit.is_climbing()
	if was_climbing and not unit.was_climbing:
		_land(unit)


## When a unit looks around, which it does several times per second.
func think(unit: PlayerUnit) -> void:
	var aura := AuraAbility.of(unit.data)
	if aura != null:
		for native: HordeUnit in _horde.index.around(unit.position, aura.radius + unit.width()):
			if unit.distance_to(native.drawn_position()) <= aura.radius:
				_horde.affect(native, aura.effect, unit.position)
	var pack := PackAbility.of(unit.data)
	var frenzy := FrenzyAbility.of(unit.data)
	var force := 1.0
	var haste := 1.0
	if pack != null:
		var others := _manager.units.filter(func(other: PlayerUnit) -> bool:
			return (
				other != unit and other.data == unit.data and other.is_alive()
				and not other.is_double and other.position.distance_to(unit.position) <= pack.radius))
		force += pack.damage * mini(others.size(), pack.most)
	if frenzy != null:
		haste += frenzy.faster * (1.0 - clampf(unit.hp / unit.max_health(), 0.0, 1.0))
	for weapon: Weapon in unit.weapons():
		weapon.force = force
		weapon.haste = haste


## A unit has just killed natives that had so much health when they were unhurt.
func feed(unit: PlayerUnit, felled: float) -> void:
	var leech := LeechAbility.of(unit.data)
	if leech != null and felled > 0.0 and unit.is_alive():
		_manager.heal(unit, felled * leech.share)


## A unit was hit.
func on_hurt(unit: PlayerUnit) -> void:
	if not unit.is_alive():
		var rise := RiseAbility.of(unit.data)
		if rise == null or unit.has_risen or unit.is_double:
			return
		unit.has_risen = true
		unit.hp = unit.max_health() * rise.share
		_horde.burst.emit(unit.position, 1.5, unit.data.color)
	var decoy := DecoyAbility.of(unit.data)
	if decoy != null and unit.decoy_left <= 0.0 and not unit.is_double:
		unit.decoy_left = decoy.interval
		var double := _manager.spawn_double(unit)
		double.fades_in = decoy.lasts
		_horde.distract(unit, double)


## Something burst that leaves smaller bursts behind.
func scatter(at: Vector3, ability: BurstAbility) -> void:
	for i: int in range(ability.seeds):
		var burst := Seed.new()
		burst.at = at + Vector3.RIGHT.rotated(Vector3.UP, (i + randf() * 0.5) * TAU / ability.seeds) * (
			ability.radius * SEED_DISTANCE)
		burst.ability = ability
		burst.left = randf_range(SEED_TIME.x, SEED_TIME.y)
		_seeds.append(burst)


func _land(unit: PlayerUnit) -> void:
	var landing := LandingAbility.of(unit.data)
	if landing == null:
		return
	# Before anybody is hurt, so that the dead fly too.
	_horde.push(unit.position, landing.push)
	_horde.exploded.emit(unit.position, landing.push, unit.data.color)
	_horde.blast(
		unit.position, landing.push.radius,
		landing.damage * Progress.factor(StatBonus.Stat.UNIT_DAMAGE), LandingAbility.TYPES,
		unit.count)
