## Territories — moves the natives that live out in the world and the guards of settlements. They
## go after what the player has in their territory, never leave it and never join a wave.
## Created by main.gd and added as a scene child (NOT an autoload).
##
## They are the only enemies that don't follow a FlowField. The route preview doesn't show them,
## and needn't: they stay where they are outlined. HordeManager does the rest, such as fighting.
class_name Territories
extends Node3D

## Seconds between two looks around of one native.
const THINK_INTERVAL: float = 0.4
## They come to the edge for whoever is this close to it, such as someone who shoots at them.
const NOTICES: float = 8.0
## This close to where it stands guard, a native is there.
const ARRIVED: float = 0.4
## Room between natives of a group when nothing happens.
const SPACING: float = 1.5
const COLOR := Color(1.0, 0.55, 0.15)

# Set by main.gd before add_child.
var horde_manager: HordeManager = null
var unit_manager: UnitManager = null
var map: MapData = null
## The strength of the natives. Groups are larger with more.
var danger: float = 1.0
## Says whether outlines show.
var route_preview: RoutePreview = null

var _outlines: Dictionary = {}   # Territory -> Node3D


func _ready() -> void:
	for territory: Territory in map.territories:
		_settle(territory)
		var ring := Selection.make_ring(territory.radius, 0.07, COLOR)
		ring.position = Vector3(territory.center.x, Selection.MARKER_HEIGHT, territory.center.z)
		ring.visible = false
		add_child(ring)
		_outlines[territory] = ring


## Put the natives of a territory in their places, the largest in the middle.
func _settle(territory: Territory) -> void:
	var place := 0
	for entry: WaveEntry in territory.group.entries:
		var count := entry.count if entry.count == 1 else maxi(roundi(entry.count * danger), 1)
		for i: int in range(count):
			var out := SPACING * sqrt(place)
			var at := territory.center + Vector3(cos(place * 2.4), 0.0, sin(place * 2.4)) * out
			var cell := BuildGrid.world_to_cell(at)
			if not BuildGrid.contains(cell) or map.is_closed(cell):
				at = territory.center
			horde_manager.spawn(entry.enemy, at, territory)
			place += 1


func _process(_delta: float) -> void:
	for territory: Territory in _outlines.keys():
		if territory.alive().is_empty():
			_outlines[territory].queue_free()
			_outlines.erase(territory)
			continue
		_outlines[territory].visible = territory.is_known and route_preview.is_planning()


func _physics_process(delta: float) -> void:
	for unit: HordeUnit in horde_manager.units:
		if unit.territory == null or unit.state != HordeUnit.State.MOVING or unit.flight != null:
			continue
		unit.think_left -= delta
		if unit.think_left <= 0.0:
			unit.think_left += THINK_INTERVAL
			_think(unit)
		_walk(unit, delta)


## Decide where to go: to what is nearest in the territory, or back to its place.
func _think(unit: HordeUnit) -> void:
	var territory := unit.territory
	var attack := unit.weapon.ability
	var nearest := INF
	var goal := unit.post
	var enemy: PlayerUnit = null
	for other: PlayerUnit in unit_manager.units:
		var spot := other.nearest_spot(unit.position)
		if not other.is_alive() or spot.distance_to(territory.center) > territory.radius + NOTICES:
			continue
		var distance := unit.position.distance_to(spot)
		if distance < nearest:
			nearest = distance
			goal = spot
			enemy = other
	if enemy != null:
		if attack.is_ranged() and attack.can_reach(
			unit.position, Terrain.ground_height(unit.position), goal
		):
			_stand(unit)   # HordeManager lets it shoot from here
			return
		if enemy.distance_to(unit.drawn_position()) <= unit.data.unit_reach:
			horde_manager.engage(unit, enemy)
			return
	else:
		var building := BuildGrid.nearest_building(territory.center, territory.radius)
		if building != null:
			goal = BuildGrid.closest_spot(building, unit.position)
			if BuildGrid.distance_to_building(building, unit.position) <= attack.reach:
				_stand(unit)
				if not attack.is_ranged():
					horde_manager.attack_building(unit, building)
				return
	if unit.position.distance_to(goal) <= ARRIVED:
		_stand(unit)
		return
	unit.mover.follow(NavManager.find_path(unit.position, goal))


func _walk(unit: HordeUnit, delta: float) -> void:
	var from := unit.position
	var to := unit.mover.walk(from, delta)
	# To the edge and no further. Whoever was thrown out may come back.
	if not unit.territory.has_spot(to) and (
		to.distance_to(unit.territory.center) > from.distance_to(unit.territory.center)
	):
		_stand(unit)
		to = from
	unit.position = to
	unit.velocity = (to - from) / delta
	unit.walked += to.distance_to(from)
	if to != from:
		unit.facing = unit.mover.facing
	unit.lateral_offset = unit.lateral_offset.move_toward(
		unit.wanted_offset, HordeManager.SPREAD_SPEED * delta)
	unit.floor_height = Terrain.height_at(unit.position + unit.lateral_offset)


func _stand(unit: HordeUnit) -> void:
	unit.mover.follow(PackedVector3Array())
