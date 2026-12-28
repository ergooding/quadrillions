## Territories — moves the natives that live out in the world and the guards of settlements. They
## go after what the player has in their territory, chase it beyond, and never join a wave.
## Created by main.gd and added as a scene child (NOT an autoload).
##
## They are the only enemies that don't follow a FlowField. The route preview doesn't show them:
## where they go depends on whom they chase. HordeManager does the rest, such as fighting.
class_name Territories
extends Node3D

## Seconds between two looks around of one native.
const THINK_INTERVAL: float = 0.4
## They come to the edge for whoever is this close to it, such as someone who shoots at them.
const NOTICES: float = 8.0
## This close to where it stands guard, a native is there.
const ARRIVED: float = 0.4
## A way that ends further from somebody than it reaches, and by this much, doesn't lead there.
const CLOSED_IN: float = 1.0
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


## Decide where to go: after the player, or back to its place.
func _think(unit: HordeUnit) -> void:
	unit.chase_left = maxf(unit.chase_left - THINK_INTERVAL, 0.0)
	unit.keeps_in = false
	var enemy := _nearest_enemy(unit)
	var path := PackedVector3Array()
	if enemy != null:
		var spot := enemy.nearest_spot(unit.position)
		if unit.territory.has_spot(spot):
			unit.territory.provoke()
		if unit.chase_left > 0.0:
			unit.chase_left = unit.data.pursuit_time
		else:
			unit.keeps_in = true
		if _fight(unit, enemy, spot):
			return
		path = NavManager.find_path(unit.position, spot)
		if unit.keeps_in or (
			not path.is_empty() and path[-1].distance_to(spot) <= unit.data.unit_reach + CLOSED_IN
		):
			unit.mover.follow(path)
			return
		# It is behind walls. Whatever is nearest has to go first.
	var building := _nearest_building(unit)
	if building != null:
		unit.territory.provoke()
		if BuildGrid.distance_to_building(building, unit.position) <= unit.weapon.ability.reach:
			_stand(unit)
			if not unit.weapon.ability.is_ranged():
				horde_manager.attack_building(unit, building)
			return
		_go(unit, BuildGrid.closest_spot(building, unit.position))
	elif enemy != null:
		unit.mover.follow(path)   # as close as it gets
	elif unit.chase_left <= 0.0:
		_go(unit, unit.post)
	# Otherwise it goes on to where it saw somebody last, and looks around there.


## The nearest of the player's units that it goes for, or null. Those who don't chase anybody
## yet only mind who is in their territory or close to it.
func _nearest_enemy(unit: HordeUnit) -> PlayerUnit:
	var territory := unit.territory
	var nearest := INF
	var result: PlayerUnit = null
	for other: PlayerUnit in unit_manager.units:
		if not other.is_alive():
			continue
		var spot := other.nearest_spot(unit.position)
		var distance := unit.position.distance_to(spot)
		if distance < nearest and (
			spot.distance_to(territory.center) <= territory.radius + NOTICES
			or (unit.chase_left > 0.0 and distance <= unit.data.pursuit_range)
		):
			nearest = distance
			result = other
	return result


## The building that it goes for, or null: one near it on a chase, or else in its territory.
func _nearest_building(unit: HordeUnit) -> Node3D:
	if unit.chase_left > 0.0:
		var near := BuildGrid.nearest_building(unit.position, unit.data.pursuit_range)
		if near != null:
			return near
	return BuildGrid.nearest_building(unit.territory.center, unit.territory.radius)


## Attack one of the player's units from here. Returns false if it is out of reach.
func _fight(unit: HordeUnit, enemy: PlayerUnit, spot: Vector3) -> bool:
	var attack := unit.weapon.ability
	if attack.is_ranged() and attack.can_reach(
		unit.position, Terrain.ground_height(unit.position), spot
	):
		_stand(unit)   # HordeManager lets it shoot from here
		return true
	if enemy.distance_to(unit.drawn_position()) <= unit.data.unit_reach:
		horde_manager.engage(unit, enemy)
		return true
	return false


func _go(unit: HordeUnit, to: Vector3) -> void:
	if unit.position.distance_to(to) <= ARRIVED:
		_stand(unit)
	else:
		unit.mover.follow(NavManager.find_path(unit.position, to))


func _walk(unit: HordeUnit, delta: float) -> void:
	var from := unit.position
	var to := unit.mover.walk(from, delta)
	if unit.keeps_in and unit.territory.has_spot(from) and not unit.territory.has_spot(to):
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
