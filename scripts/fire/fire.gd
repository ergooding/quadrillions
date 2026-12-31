## Fire — burns trees and whatever else is made of what burns, and spreads between them. It starts where
## something that ignites hits or bursts; see AttackAbility and BurstAbility. Whoever stands in it
## or is hit by such a thing can catch fire themselves; see BurningBodies.
## Created by main.gd and added as a scene child (NOT an autoload).
##
## It goes one step on with every step of the weather, whose wind drives it and whose rain
## puts it out. What a cell or a building is made of decides how well it burns. Trees that
## burn down are gone for good, which can open a way through a forest.
class_name Fire
extends Node3D

## Something new has caught fire while nothing was burning.
signal broke_out(at: Vector3)

const SIDES: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1),
	Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1),
]
const FLAMES_PER_CELL: int = 3
const MOST_FLAMES: int = 6000
const FLAME_HEIGHT: float = 1.3
const FLAME_RADIUS: float = 0.28

# Set by main.gd before add_child.
var recipe: FireRecipe = null
var map: MapData = null
var weather: Weather = null
var horde_manager: HordeManager = null
var unit_manager: UnitManager = null
var repairs: Repairs = null

## Who is on fire.
var bodies := BurningBodies.new()

var _cells: Dictionary = {}       # burning cell -> seconds left
var _buildings: Dictionary = {}   # burning building node -> seconds left
var _ground: Dictionary = {}      # cell that burns by itself -> seconds left
var _burnt: Array[Vector2i] = []  # cells to be cleared
var _clear_left: float = 0.0
var _chance := RandomNumberGenerator.new()
var _flames: MultiMesh = null
var _flames_outdated: bool = false


func _ready() -> void:
	_chance.seed = hash([map.run_seed, "fire"])
	weather.stepped.connect(_on_weather_stepped)
	horde_manager.ignited.connect(ignite)
	horde_manager.scorched.connect(scorch)
	BuildGrid.building_unregistered.connect(func(building: Node3D, _data: BuildingData) -> void:
		_flames_outdated = _buildings.erase(building) or _flames_outdated)

	_flames = MultiMesh.new()
	_flames.transform_format = MultiMesh.TRANSFORM_3D
	_flames.use_custom_data = true
	_flames.mesh = _make_flame()
	_flames.instance_count = MOST_FLAMES
	_flames.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = _flames
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/fire/flame.gdshader")
	node.material_override = weather.follow(material)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var side := float(BuildGrid.GRID_SIZE)
	node.custom_aabb = AABB(Vector3(0.0, -5.0, 0.0), Vector3(side, 40.0, side))
	add_child(node)

	bodies.name = "BurningBodies"
	bodies.recipe = recipe
	bodies.weather = weather
	bodies.horde_manager = horde_manager
	bodies.unit_manager = unit_manager
	add_child(bodies)
	bodies.set_look(_flames.mesh, material)


func _process(_delta: float) -> void:
	if _flames_outdated:
		_flames_outdated = false
		_draw()


# ---------------------------------------------------------------------------
# What burns
# ---------------------------------------------------------------------------

func burning_cells() -> int:
	return _cells.size()


func is_burning(building: Node3D) -> bool:
	return _buildings.has(building)


## Set fire to what can burn within a radius around a spot, each with a chance times how
## easily it catches fire. What the player's side shoots spares buildings, though fire that
## spreads from a forest still reaches them, and sets fire to natives but not to units.
func ignite(at: Vector3, radius: float, chance: float, by_player: bool = false) -> void:
	bodies.ignite(at, radius, chance, by_player, _chance)
	var middle := BuildGrid.world_to_cell(at)
	var reach := ceili(radius)
	for x: int in range(-reach, reach + 1):
		for y: int in range(-reach, reach + 1):
			var cell := middle + Vector2i(x, y)
			if by_player and BuildGrid.get_building(cell) != null:
				continue
			if Vector2(x, y).length() <= maxf(radius, 0.5):
				_try_cell(cell, chance)


## Have the ground around a spot burn for some seconds, whatever it is made of. It hurts who is on
## it, but doesn't spread or leave anything behind. Under buildings, water and rock it doesn't.
func scorch(at: Vector3, radius: float, seconds: float) -> void:
	var middle := BuildGrid.world_to_cell(at)
	var reach := ceili(radius)
	for x: int in range(-reach, reach + 1):
		for y: int in range(-reach, reach + 1):
			var cell := middle + Vector2i(x, y)
			if Vector2(x, y).length() > radius or not BuildGrid.contains(cell) or (
				BuildGrid.get_building(cell) != null or map.is_closed(cell)
			):
				continue
			_ground[cell] = maxf(_ground.get(cell, 0.0), seconds)
			_flames_outdated = true


func _try_cell(cell: Vector2i, chance: float) -> void:
	if not BuildGrid.contains(cell):
		return
	var building := BuildGrid.get_building(cell)
	var fuel := _fuel_of(building, cell)
	if fuel == null or _chance.randf() >= chance * fuel.flammability:
		return
	if _cells.is_empty() and _buildings.is_empty():
		broke_out.emit(BuildGrid.cell_to_world_center(cell, Vector2i.ONE))
	if building != null:
		_buildings[building] = fuel.burn_time
	else:
		_cells[cell] = fuel.burn_time * _chance.randf_range(0.7, 1.3)
	_flames_outdated = true


## What would burn in a cell that isn't on fire yet, or null. The natives keep their
## settlements clear of anything that burns.
func _fuel_of(building: Node3D, cell: Vector2i) -> Substance:
	if building != null:
		var data: BuildingData = building.get_meta("building_data")
		var made_of := data.made_of()
		return null if made_of == null or made_of.flammability == 0.0 or is_burning(building) else made_of
	if _cells.has(cell):
		return null
	var thing := map.scenery_at(cell)
	if thing == null or thing.made_of() == null or thing.made_of().flammability == 0.0:
		return null
	return null if map.is_settled(cell) or cell in _burnt else thing.made_of()


# ---------------------------------------------------------------------------
# Steps
# ---------------------------------------------------------------------------

func _on_weather_stepped(time: float) -> void:
	bodies.step(time)
	if _cells.is_empty() and _buildings.is_empty() and _burnt.is_empty() and _ground.is_empty():
		return
	_burn_those_inside(time)
	for cell: Vector2i in _ground.keys():
		_ground[cell] -= time * lerpf(
			1.0, recipe.rain_quench, recipe.soaked(weather.at(BuildGrid.cell_to_world_center(cell, Vector2i.ONE))))
		if _ground[cell] <= 0.0 or BuildGrid.get_building(cell) != null:
			_ground.erase(cell)
			_flames_outdated = true
	for cell: Vector2i in _cells.keys():
		var here := weather.at(BuildGrid.cell_to_world_center(cell, Vector2i.ONE))
		_spread(cell, map.material_at(cell), here, time)
		_cells[cell] -= time * lerpf(1.0, recipe.rain_quench, recipe.soaked(here))
		if _cells[cell] <= 0.0:
			_cells.erase(cell)
			# Rain puts out most of what it reaches in time.
			if _chance.randf() >= recipe.soaked(here):
				_burnt.append(cell)
			_flames_outdated = true
	for building: Node3D in _buildings.keys():
		if _buildings.has(building):
			_burn_building(building, time)
	_clear_left -= time
	if _clear_left <= 0.0 and not _burnt.is_empty():
		_clear_left = recipe.clear_interval
		var cells := _burnt
		_burnt = []
		Terrain.clear(cells)


func _spread(from: Vector2i, fuel: Substance, here: Vector4, time: float) -> void:
	var chance := recipe.spread * fuel.heat * time * (1.0 - recipe.soaked(here))
	if chance <= 0.0:
		return
	var wind := Vector2(here.z, here.w)
	for side: Vector2i in SIDES:
		var push := wind.dot(Vector2(side).normalized()) * recipe.wind_push
		var with_wind := chance * (1.0 + push if push > 0.0 else 1.0 / (1.0 - push))
		_try_cell(from + side, with_wind)
		if wind.length() > recipe.jump_wind and push > 0.0:
			_try_cell(from + side * 2, with_wind * 0.5)


func _burn_building(building: Node3D, time: float) -> void:
	var data: BuildingData = building.get_meta("building_data")
	var area := BuildGrid.footprint_of(building)
	var here := weather.at(building.position)
	for x: int in range(area.position.x, area.end.x):
		for y: int in range(area.position.y, area.end.y):
			_spread(Vector2i(x, y), data.made_of(), here, time)
	var quench := lerpf(1.0, recipe.rain_quench, recipe.soaked(here))
	if repairs.is_worked_on(building):
		quench *= recipe.repair_quench
	_buildings[building] -= time * quench
	if _buildings[building] <= 0.0:
		_buildings.erase(building)
		_flames_outdated = true
	var damage := BuildGrid.full_health_of(building) * recipe.building_damage * time
	var left := BuildGrid.get_health(building)
	if horde_manager.recorder != null and left > 0.0:
		horde_manager.recorder.took(null, data, minf(damage, left), damage >= left, building.position)
	BuildGrid.damage_building(building, damage)


## Natives and the player's units alike. They can catch fire, and then burn on outside.
func _burn_those_inside(time: float) -> void:
	if _cells.is_empty() and _ground.is_empty():
		return
	for enemy: HordeUnit in horde_manager.units:
		if _is_on_fire(BuildGrid.world_to_cell(enemy.drawn_position())):
			horde_manager.burn(enemy, recipe.damage * time)
			bodies.try_native(enemy, recipe.body_catches * time, _chance)
	for unit: PlayerUnit in unit_manager.units:
		# A copy, because whoever dies leaves the squad.
		var members := [null] if unit.squad == null else unit.squad.members.duplicate()
		for member: Squad.Member in members:
			var spot := unit.position if member == null else member.position
			if _is_on_fire(BuildGrid.world_to_cell(spot)):
				unit_manager.damage(unit, recipe.damage * time, spot, Blow.new(Blow.Cause.FIRE))
				if member == null or member in unit.squad.members:
					bodies.try_unit(unit, member, recipe.body_catches * time, _chance)


func _is_on_fire(cell: Vector2i) -> bool:
	return _cells.has(cell) or _ground.has(cell)


# ---------------------------------------------------------------------------
# Drawing
# ---------------------------------------------------------------------------

func _draw() -> void:
	var count := 0
	for cell: Vector2i in _cells:
		count = _add_flames(count, cell, 0.0)
	for cell: Vector2i in _ground:
		if not _cells.has(cell):
			count = _add_flames(count, cell, 0.0)
	for building: Node3D in _buildings:
		var area := BuildGrid.footprint_of(building)
		var data: BuildingData = building.get_meta("building_data")
		for x: int in range(area.position.x, area.end.x):
			for y: int in range(area.position.y, area.end.y):
				count = _add_flames(count, Vector2i(x, y), data.height * 0.7)
	_flames.visible_instance_count = count


func _add_flames(count: int, cell: Vector2i, up: float) -> int:
	var variation := RandomNumberGenerator.new()
	variation.seed = hash(cell)
	var middle := BuildGrid.cell_to_world_center(cell, Vector2i.ONE)
	for i: int in range(FLAMES_PER_CELL):
		if count >= MOST_FLAMES:
			break
		var at := middle + Vector3(variation.randf_range(-0.4, 0.4), 0.0, variation.randf_range(-0.4, 0.4))
		at = Terrain.lift(at) + Vector3(0.0, up, 0.0)
		var size := variation.randf_range(0.7, 1.5)
		_flames.set_instance_transform(count, Transform3D(Basis.from_scale(Vector3.ONE * size), at))
		_flames.set_instance_custom_data(count, Color(fposmod(size * 9.7 + i * 0.37, 1.0), 0.0, 0.0, 0.0))
		count += 1
	return count


func _make_flame() -> Mesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = FLAME_RADIUS
	mesh.height = FLAME_HEIGHT
	mesh.radial_segments = 6
	mesh.rings = 4
	mesh.cap_bottom = false
	return mesh


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

func save(links: SaveLinks) -> Dictionary:
	return {
		"cells": _cells, "buildings": links.numbered(_buildings), "ground": _ground,
		"burnt": _burnt, "clear_left": _clear_left,
		"chance_seed": _chance.seed, "chance_state": _chance.state,
		"bodies": bodies.save(links),
	}


func restore(saved: Dictionary, links: SaveLinks) -> void:
	_cells = saved["cells"]
	_buildings = links.with_things(saved["buildings"])
	_ground = saved["ground"]
	_burnt.assign(saved["burnt"])
	_clear_left = saved["clear_left"]
	_chance.seed = saved["chance_seed"]
	_chance.state = saved["chance_state"]
	bodies.restore(saved.get("bodies", []), links)
	_flames_outdated = true
