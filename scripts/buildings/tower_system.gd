## TowerSystem — lets every building with an AttackAbility shoot at enemies.
## Created by main.gd and added as a scene child (NOT an autoload).
class_name TowerSystem
extends Node

## Emitted when a building shoots at a spot on the ground.
signal fired(building: Node3D, at: Vector3)
## Emitted when a building has fired all of its rounds, and loads for so many seconds.
signal reloading(building: Node3D, seconds: float)

## Which of the enemies in reach a building goes for.
enum Aim { NEAREST, TOUGHEST, WEAKEST, FIRST }

## The same in words, for the player.
const AIM_NAMES: Array[String] = ["nearest", "toughest", "weakest", "closest to the Town Hall"]

## Where a salvo looks for its next target, in times its cone, before it chooses anew.
const LOOKS_WIDER: Array[float] = [1.0, 4.0, 12.0]

## Seconds between two looks at what makes towers faster.
const HASTE_INTERVAL: float = 0.25

# Injected by main.gd before add_child.
var horde_manager: HordeManager = null
## Draws the shots.
var shots: Shots = null

var _weapons: Dictionary = {}   # building node -> Weapon
var _aims: Dictionary = {}      # building node -> Aim, or missing for NEAREST
var _altars: Dictionary = {}    # building node -> AltarAbility
## Towers with others of their type on the same run of wall -> how much faster that makes them.
var _kin: Dictionary = {}
var _kin_outdated: bool = true
var _were_faster: bool = false
var _time: float = 0.0
var _haste_left: float = 0.0


func _ready() -> void:
	BuildGrid.building_registered.connect(_on_building_registered)
	BuildGrid.building_unregistered.connect(_on_building_unregistered)
	BuildGrid.building_upgraded.connect(_on_building_upgraded)
	BuildGrid.building_improved.connect(_on_building_improved)
	BuildGrid.buildings_changed.connect(func() -> void: _kin_outdated = true)
	BuildGrid.buildings_lowered.connect(
		func(_buildings: Array[Node3D], _are_down: bool) -> void: _kin_outdated = true)
	Progress.assets_changed.connect(_on_assets_changed)


func _physics_process(delta: float) -> void:
	_time += delta
	_haste_left -= delta
	if _haste_left <= 0.0:
		_haste_left = HASTE_INTERVAL
		_look_who_is_faster()
	if horde_manager.units.is_empty() and horde_manager.native_buildings.standing.is_empty():
		return

	for building: Node3D in _weapons:
		var weapon: Weapon = _weapons[building]
		weapon.tick(delta)
		if not weapon.is_ready():
			continue
		var enemy := _keep_enemy(building, weapon)
		if enemy == null:
			enemy = _choose_enemy(building, weapon.ability)
		if enemy != null:
			if weapon.ability.cone > 0.0:
				weapon.last_target = enemy.get_instance_id()
				weapon.aim = enemy.spot_towards(building.position) - building.position
			# First it turns there.
			fired.emit(building, enemy.position)
			var look := BuildingLook.of(building)
			weapon.is_rested = (
				weapon.ability.rested_after > 0.0
				and _time - weapon.used_at >= weapon.ability.rested_after)
			if weapon.ability.rounds > 0 and _time - weapon.used_at >= weapon.ability.reload:
				weapon.rest()
			weapon.used_at = _time
			var muzzles := look.muzzles(weapon.ability.salvo)
			weapon.barrels = look.barrels_in_turn()
			weapon.barrel_gap = look.barrel_gap()
			weapon.attack(
				enemy, enemy.spot_towards(building.position), horde_manager, shots,
				muzzles[0], look.barrel_side(), building.position, muzzles)
			weapon.is_rested = false
			if weapon.is_reloading():
				reloading.emit(building, weapon.cooldown / maxf(weapon.haste, 0.01))


# ---------------------------------------------------------------------------
# What makes towers faster
# ---------------------------------------------------------------------------

## How much faster a tower is for the others of its type on the same run of wall, as a share.
func kin_haste_of(building: Node3D) -> float:
	if _kin_outdated:
		_count_kin()
	return _kin.get(building, 0.0)


## The same for a building with an AltarAbility nearby that stands still.
func altar_haste_of(building: Node3D) -> float:
	var result := 0.0
	for altar: Node3D in _altars:
		var ability: AltarAbility = _altars[altar]
		if altar != building and ability.haste > result and not BuildGrid.is_walking(altar) and (
			BuildGrid.distance_to_building(altar, building.position) <= ability.radius
		):
			result = ability.haste
	return result


## How many times as fast as its type a building shoots.
func haste_of(building: Node3D) -> float:
	var data: BuildingData = building.get_meta("building_data")
	if not data.is_tower():
		return 1.0
	return (1.0 + kin_haste_of(building)) * (1.0 + altar_haste_of(building))


func _look_who_is_faster() -> void:
	if _kin_outdated:
		_count_kin()
	var may_be_faster := not _kin.is_empty() or not _altars.is_empty()
	if not may_be_faster and not _were_faster:
		return
	_were_faster = may_be_faster
	for building: Node3D in _weapons:
		_weapons[building].haste = haste_of(building)


## Go along each run of wall and count the towers of each type in it. Walls and towers carry it on,
## at the corners too. A wall that is lowered breaks it.
func _count_kin() -> void:
	_kin_outdated = false
	_kin.clear()
	if not _weapons.values().any(func(weapon: Weapon) -> bool: return weapon.ability.kin_haste > 0.0):
		return
	var seen: Dictionary = {}   # building node -> true
	for start: Node3D in _weapons:
		if seen.has(start) or not _carries_on(start):
			continue
		seen[start] = true
		var run: Array[Node3D] = [start]
		var next := 0
		while next < run.size():
			for cell: Vector2i in Masonry.cells_around(BuildGrid.footprint_of(run[next])):
				var other := BuildGrid.get_building(cell)
				if other != null and not seen.has(other) and _carries_on(other):
					seen[other] = true
					run.append(other)
			next += 1
		var kinds: Dictionary = {}   # id of a type -> its towers
		for building: Node3D in run:
			if _weapons.has(building) and _weapons[building].ability.kin_haste > 0.0:
				var id: String = (building.get_meta("building_data") as BuildingData).id
				if not kinds.has(id):
					kinds[id] = []
				kinds[id].append(building)
		for towers: Array in kinds.values():
			for building: Node3D in towers:
				var attack: AttackAbility = _weapons[building].ability
				var haste := minf(attack.kin_haste * (towers.size() - 1), attack.kin_most)
				if haste > 0.0:
					_kin[building] = haste


func _carries_on(building: Node3D) -> bool:
	var data: BuildingData = building.get_meta("building_data")
	return (data.is_wall() or data.is_tower()) and (
		not BuildGrid.is_lowered(building) and not BuildGrid.is_site(building)
		and not BuildGrid.is_walking(building))


# ---------------------------------------------------------------------------
# Whom they shoot at
# ---------------------------------------------------------------------------


## What a building shoots with, or null.
func weapon_of(building: Node3D) -> Weapon:
	return _weapons.get(building)


func aim_of(building: Node3D) -> Aim:
	return _aims.get(building, Aim.NEAREST)


## What the player set for new towers of this type in the settings.
static func default_aim_of(data: BuildingData) -> Aim:
	var id := StringName("aim_" + data.id)
	if not Settings.DEFAULTS.has(id):
		return Aim.NEAREST
	return clampi(Settings.choice(id), 0, AIM_NAMES.size() - 1) as Aim


func set_aim(building: Node3D, aim: Aim) -> void:
	if _weapons.has(building):
		_aims[building] = aim


## True if a building has something in reach to shoot at.
func has_target(building: Node3D) -> bool:
	var weapon: Weapon = _weapons.get(building)
	return weapon != null and _choose_enemy(building, weapon.ability) != null


## Whom a salvo with a cone goes on at: the same as before, or else whoever is closest to that side, so
## that the stream swings through the crowd instead of jumping around. null if it may choose anew,
## because it begins or because nobody is left there.
func _keep_enemy(building: Node3D, weapon: Weapon) -> HordeUnit:
	var attack := weapon.ability
	if attack.cone <= 0.0 or weapon.rounds_fired == 0 or _time - weapon.used_at >= attack.reload:
		return null
	var from := building.position
	var last := instance_from_id(weapon.last_target) as HordeUnit
	if last != null and last.state != HordeUnit.State.DEAD and not last.is_building() and (
		attack.can_reach(from, Terrain.floor_height(building), last.spot_towards(from))
	):
		return last
	for wider: float in LOOKS_WIDER:
		var ahead := horde_manager.in_cone(from, weapon.aim, attack.cone * wider, attack, 1)
		if not ahead.is_empty():
			return ahead[0]
	return null


## The enemy that a building can hit and wants to hit most, or null.
func _choose_enemy(building: Node3D, attack: AttackAbility) -> HordeUnit:
	var from := building.position
	var height := Terrain.floor_height(building)
	var aim := aim_of(building)
	var goal := BuildGrid.get_unique("town_hall")
	var best_rank := INF
	var best := horde_manager.index.best_target(
		from, height, attack, aim, goal.position if goal != null else from)
	if best != null:
		return best
	# Native buildings only while there is nobody else.
	for enemy: HordeUnit in horde_manager.index.houses(from, attack.longest_reach(height)):
		var spot := enemy.spot_towards(from)
		var rank := from.distance_to(spot)
		match aim:
			Aim.TOUGHEST:
				rank -= enemy.hp * 1000.0
			Aim.WEAKEST:
				rank += enemy.hp * 1000.0
			Aim.FIRST:
				if goal != null:
					rank = goal.position.distance_to(enemy.position)
		if rank < best_rank and attack.can_reach(from, height, spot):
			best_rank = rank
			best = enemy
	return best


func _on_building_registered(building: Node3D, data: BuildingData, _cell: Vector2i) -> void:
	_kin_outdated = true
	_altars.erase(building)
	if AltarAbility.of(data) != null:
		_altars[building] = AltarAbility.of(data)
	var attack := Improvements.attack_of(building)
	if attack != null:
		# With its next level it registers again, and keeps its aim.
		if not _aims.has(building):
			_aims[building] = default_aim_of(data)
		_weapons[building] = Weapon.new(attack, StatBonus.Stat.TOWER_DAMAGE, UpkeepAbility.of(data))
		_weapons[building].count = KillCount.of_building(building)
		_weapons[building].thinks = data.intelligence > 0


func _on_building_upgraded(building: Node3D, _old_data: BuildingData, data: BuildingData) -> void:
	var before: Weapon = _weapons.get(building)
	_weapons.erase(building)
	_on_building_registered(building, data, Vector2i.ZERO)
	if before != null and _weapons.has(building):
		_weapons[building].used_at = before.used_at


func _on_building_improved(building: Node3D) -> void:
	if _weapons.has(building):
		_weapons[building].ability = Improvements.attack_of(building)


func _on_assets_changed() -> void:
	_kin_outdated = true
	_altars.clear()
	for building: Node3D in BuildGrid.buildings_by_age():
		var altar := AltarAbility.of(building.get_meta("building_data"))
		if altar != null and not BuildGrid.is_site(building):
			_altars[building] = altar
	for building: Node3D in _weapons:
		_on_building_improved(building)


func _on_building_unregistered(building: Node3D, _data: BuildingData) -> void:
	_weapons.erase(building)
	_aims.erase(building)
	_altars.erase(building)
	_kin.erase(building)


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

func save(links: SaveLinks) -> Dictionary:
	var weapons: Dictionary = {}
	for building: Node3D in _weapons:
		weapons[links.number_of(building)] = (_weapons[building] as Weapon).save(links)
	return {"weapons": weapons, "aims": links.numbered(_aims), "time": _time}


func restore(saved: Dictionary, links: SaveLinks) -> void:
	for number: int in saved["weapons"]:
		if _weapons.has(links.building(number)):
			(_weapons[links.building(number)] as Weapon).restore(saved["weapons"][number], links)
	_aims = links.with_things(saved["aims"])
	_time = saved.get("time", 0.0)
