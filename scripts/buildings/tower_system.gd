## TowerSystem — lets every building with an AttackAbility shoot at enemies.
## Created by main.gd and added as a scene child (NOT an autoload).
class_name TowerSystem
extends Node

## Emitted when a building shoots at a spot on the ground.
signal fired(building: Node3D, at: Vector3)

## Which of the enemies in reach a building goes for.
enum Aim { NEAREST, TOUGHEST, WEAKEST, FIRST }

## The same in words, for the player.
const AIM_NAMES: Array[String] = ["nearest", "toughest", "weakest", "closest to the Town Hall"]

## Native buildings are only shot at while no other native is in reach.
const BUILDINGS_LAST: float = 1.0e9

# Injected by main.gd before add_child.
var horde_manager: HordeManager = null
## Draws the shots.
var shots: Shots = null

var _weapons: Dictionary = {}   # building node -> Weapon
var _aims: Dictionary = {}      # building node -> Aim, if it isn't NEAREST


func _ready() -> void:
	BuildGrid.building_registered.connect(_on_building_registered)
	BuildGrid.building_unregistered.connect(_on_building_unregistered)
	BuildGrid.building_upgraded.connect(_on_building_upgraded)
	BuildGrid.building_improved.connect(_on_building_improved)


func _physics_process(delta: float) -> void:
	if horde_manager.units.is_empty() and horde_manager.native_buildings.standing.is_empty():
		return

	for building: Node3D in _weapons:
		var weapon: Weapon = _weapons[building]
		weapon.tick(delta)
		if not weapon.is_ready():
			continue
		var enemy := _choose_enemy(building, weapon.ability)
		if enemy != null:
			# First it turns there.
			fired.emit(building, enemy.position)
			var look := BuildingLook.of(building)
			weapon.attack(
				enemy, enemy.spot_towards(building.position), horde_manager, shots,
				look.muzzle(), look.barrel_side(), building.position)


func aim_of(building: Node3D) -> Aim:
	return _aims.get(building, Aim.NEAREST)


func set_aim(building: Node3D, aim: Aim) -> void:
	if _weapons.has(building):
		_aims[building] = aim


## True if a building has something in reach to shoot at.
func has_target(building: Node3D) -> bool:
	var weapon: Weapon = _weapons.get(building)
	return weapon != null and _choose_enemy(building, weapon.ability) != null


## The enemy that a building can hit and wants to hit most, or null.
func _choose_enemy(building: Node3D, attack: AttackAbility) -> HordeUnit:
	var from := building.position
	var height := Terrain.floor_height(building)
	var aim := aim_of(building)
	var goal := BuildGrid.get_unique("town_hall")
	var best: HordeUnit = null
	var best_rank := INF
	var longest := attack.longest_reach(height)
	best = horde_manager.swarm.best_target(from, height, PackedFloat32Array([
		longest, attack.least_reach, attack.reach, attack.height_bonus,
		1.0 if attack.is_ranged() else 0.0, 1.0 if attack.is_lobbed else 0.0]), aim,
		goal.position if goal != null else from)
	if best != null:
		return best
	for enemy: HordeUnit in horde_manager.index.houses(from, longest):
		var spot := enemy.position if not enemy.is_building() else enemy.spot_towards(from)
		var distance := from.distance_to(spot)
		var rank := distance
		match aim:
			Aim.TOUGHEST:
				rank -= enemy.hp * 1000.0
			Aim.WEAKEST:
				rank += enemy.hp * 1000.0
			Aim.FIRST:
				if goal != null:
					rank = goal.position.distance_to(enemy.position)
		if enemy.is_building():
			rank += BUILDINGS_LAST
		if rank < best_rank and attack.can_reach(from, height, spot):
			best_rank = rank
			best = enemy
	return best


func _on_building_registered(building: Node3D, data: BuildingData, _cell: Vector2i) -> void:
	var attack := Improvements.attack_of(building)
	if attack != null:
		_weapons[building] = Weapon.new(attack, StatBonus.Stat.TOWER_DAMAGE, UpkeepAbility.of(data))
		_weapons[building].count = KillCount.of_building(building)


func _on_building_upgraded(building: Node3D, _old_data: BuildingData, data: BuildingData) -> void:
	_weapons.erase(building)
	_on_building_registered(building, data, Vector2i.ZERO)


func _on_building_improved(building: Node3D) -> void:
	if _weapons.has(building):
		_weapons[building].ability = Improvements.attack_of(building)


func _on_building_unregistered(building: Node3D, _data: BuildingData) -> void:
	_weapons.erase(building)
	_aims.erase(building)


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

func save(links: SaveLinks) -> Dictionary:
	var weapons: Dictionary = {}
	for building: Node3D in _weapons:
		weapons[links.number_of(building)] = (_weapons[building] as Weapon).save(links)
	return {"weapons": weapons, "aims": links.numbered(_aims)}


func restore(saved: Dictionary, links: SaveLinks) -> void:
	for number: int in saved["weapons"]:
		if _weapons.has(links.building(number)):
			(_weapons[links.building(number)] as Weapon).restore(saved["weapons"][number], links)
	_aims = links.with_things(saved["aims"])
