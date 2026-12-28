## NativeBuildings — runs the buildings of the natives: they send out the waves, shoot, heal and
## let out guards, whatever their parts say. HordeManager owns it, as it does WaveSpawner, and
## hurts them like any other enemy. SettlementField draws them.
class_name NativeBuildings
extends Node

## Emitted when one has been destroyed, after it was taken off its settlement.
signal destroyed(building: NativeBuilding)
## Emitted right after that if it was the last one of its settlement.
signal settlement_destroyed(settlement: Settlement)
## Emitted when one is attacked. A settlement under attack emits it many times.
signal hurt(building: NativeBuilding)

## Seconds between two looks of a building that shoots and has nobody in reach.
const LOOK_INTERVAL: float = 0.25

# Set by HordeManager before add_child.
var horde_manager: HordeManager = null
var map: MapData = null

## Every one that stands.
var standing: Array[NativeBuilding] = []
## How many buildings sent out natives at the start.
var senders_at_start: int = 0


func _ready() -> void:
	for settlement: Settlement in map.settlements:
		for place: Settlement.Place in settlement.places:
			var building := NativeBuilding.new(place.data, place.at, settlement)
			place.data.look_up_parts()
			settlement.buildings.append(building)
			standing.append(building)
	senders_at_start = sender_count()


func _exit_tree() -> void:
	# Buildings and settlements refer to each other, which would keep both in memory.
	for settlement: Settlement in map.settlements:
		settlement.buildings.clear()


func _physics_process(delta: float) -> void:
	for building: NativeBuilding in standing:
		building.is_seen = building.settlement.is_revealed
		if building.is_affected:
			building.recover(delta)
		building.guard_left = maxf(building.guard_left - delta, 0.0)
		if building.weapon != null:
			building.weapon.tick(delta)
			if building.weapon.is_ready():
				_shoot(building)
		if building.data.mends:
			_mend(building, delta)


## How many of those stand that natives of a wave set out from.
func sender_count() -> int:
	return standing.filter(func(building: NativeBuilding) -> bool:
		return SendAbility.of(building.data) != null).size()


## The share of the senders of the start that still stand, from 0 to 1.
func strength() -> float:
	return float(sender_count()) / maxi(senders_at_start, 1)


## HordeManager has taken health from one. Its settlement defends itself.
func on_hurt(building: NativeBuilding) -> void:
	hurt.emit(building)
	for other: NativeBuilding in building.settlement.buildings:
		var guard := GuardAbility.of(other.data)
		if guard == null or other.guard_left > 0.0 or other.state == HordeUnit.State.DEAD:
			continue
		other.guard_left = guard.interval
		var territory := building.settlement.territory()
		var alive := territory.alive().size()
		for i: int in range(mini(guard.count, guard.most - alive)):
			var out := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * (other.data.radius + 0.4)
			horde_manager.spawn(guard.enemy, other.position + out, territory)


## HordeManager says that one has no health left.
func remove(building: NativeBuilding) -> void:
	var settlement := building.settlement
	standing.erase(building)
	settlement.buildings.erase(building)
	destroyed.emit(building)
	if settlement.buildings.is_empty():
		settlement.is_destroyed = true
		settlement_destroyed.emit(settlement)


func _shoot(building: NativeBuilding) -> void:
	var from := building.position
	var attack := building.weapon.ability
	var target := horde_manager.unit_manager.nearest_in_reach(
		attack, from, Terrain.ground_height(from))
	var muzzle := Terrain.lift(from) + Vector3.UP * building.data.height * 0.9
	if target != null:
		building.weapon.use()
		var spot := target.nearest_spot(from)
		horde_manager.shots.fire(muzzle, spot, attack)
		horde_manager.unit_manager.damage(target, attack.damage, spot)
		return
	var other := horde_manager.building_in_reach(attack, from, Terrain.ground_height(from))
	if other == null:
		building.weapon.cooldown = LOOK_INTERVAL
		return
	building.weapon.use()
	horde_manager.shots.fire(muzzle, other.position, attack)
	horde_manager.hit_building(other, attack.damage)


## Heal the natives and buildings around it.
func _mend(building: NativeBuilding, delta: float) -> void:
	building.mend_left -= delta
	if building.mend_left > 0.0:
		return
	var mend := MendAbility.of(building.data)
	building.mend_left = mend.interval
	for other: HordeUnit in horde_manager.index.around(building.position, mend.radius):
		if other != building and other.position.distance_to(building.position) <= mend.radius:
			other.hp = minf(other.hp + mend.amount, other.data.max_health)
