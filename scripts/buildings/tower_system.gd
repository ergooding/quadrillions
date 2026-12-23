## TowerSystem — lets every building with an AttackAbility shoot at enemies.
## Created by main.gd and added as a scene child (NOT an autoload).
class_name TowerSystem
extends Node

# Injected by main.gd before add_child.
var horde_manager: HordeManager = null
## Parent for the shots.
var effects_parent: Node3D = null

var _weapons: Dictionary = {}   # building node -> Weapon


func _ready() -> void:
	BuildGrid.building_registered.connect(_on_building_registered)
	BuildGrid.building_unregistered.connect(_on_building_unregistered)
	BuildGrid.building_upgraded.connect(_on_building_upgraded)


func _physics_process(delta: float) -> void:
	if horde_manager.units.is_empty():
		return

	for building: Node3D in _weapons:
		var weapon: Weapon = _weapons[building]
		weapon.tick(delta)
		if not weapon.is_ready():
			continue
		var enemy := _nearest_enemy(building, weapon.ability)
		if enemy != null:
			weapon.attack(
				enemy, building.global_position, enemy.position, horde_manager, effects_parent
			)


## The nearest living enemy that a building can hit, or null.
func _nearest_enemy(building: Node3D, attack: AttackAbility) -> HordeUnit:
	var from := building.global_position
	var height := Terrain.floor_height(building)
	var nearest: HordeUnit = null
	var nearest_distance_sq := INF
	for enemy: HordeUnit in horde_manager.units:
		if enemy.state == HordeUnit.State.DEAD:
			continue
		var distance_sq := from.distance_squared_to(enemy.position)
		if distance_sq < nearest_distance_sq and attack.can_reach(from, height, enemy.position):
			nearest_distance_sq = distance_sq
			nearest = enemy
	return nearest


func _on_building_registered(building: Node3D, data: BuildingData, _cell: Vector2i) -> void:
	var attack := AttackAbility.of(data)
	if attack != null:
		_weapons[building] = Weapon.new(attack)


func _on_building_upgraded(building: Node3D, _old_data: BuildingData, data: BuildingData) -> void:
	_weapons.erase(building)
	_on_building_registered(building, data, Vector2i.ZERO)


func _on_building_unregistered(building: Node3D, _data: BuildingData) -> void:
	_weapons.erase(building)
