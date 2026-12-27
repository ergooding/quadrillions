## main.gd — root script, assembles the scene programmatically.
## Constructs: map, ground, lighting, environment, camera rig,
## NavigationRegion3D, buildings parent, HUD, and BuildingPlacer.
extends Node3D

const MAP_SIZE: int = BuildGrid.GRID_SIZE
## Cells along each side of a tile of the ground.
const GROUND_TILE: int = 24
## Points of the ground's mesh per cell. The same as DETAIL in ground.gdshader.
const GROUND_DETAIL: int = 4

# Building data resources loaded from .tres files.
var _building_types: Array[BuildingData] = []

# Node references set during _ready().
var _camera_rig: CameraRig = null
var _buildings_parent: Node3D = null
var _placer: BuildingPlacer = null
var _hud: HUD = null
var _selection: Selection = null
var _unit_orders: UnitOrders = null
var _horde_manager: HordeManager = null
var _tower_system: TowerSystem = null
var _unit_manager: UnitManager = null
var _training: Training = null
var _walking_buildings: WalkingBuildings = null
var _construction: Construction = null
var _forestry: Forestry = null
var _upgrades: Upgrades = null
var _history: BuildHistory = null
var _map: MapData = null
var _popups: LootPopups = null
var _game_over_screen: GameOverScreen = null
var _route_preview: RoutePreview = null
## Only there in debug mode.
var _debug_mode: DebugMode = null
var _ground_material: ShaderMaterial = null
## The terrain as the ground's shader gets it, one pixel per cell.
var _terrain_tint: Image = null
var _terrain_traits: Image = null
var _sun: DirectionalLight3D = null
var _weather: Weather = null

# How far the build grid has faded in, from 0 to 1.
var _grid_shown: float = 0.0

# Debug nav visibility toggle.
var _nav_debug_visible: bool = false

# Win condition tracking.
var _final_wave_done: bool = false
var _win_shown: bool = false

# What is being demolished right now, for the message about it.
var _removed_names: PackedStringArray = []
var _removal_refund: Dictionary = {}

## Whether units were selected before the last change of the selection.
var _had_units: bool = false


func _ready() -> void:
	# Camera, building and HUD keep working while time is stopped. They inherit
	# this mode; the simulation nodes opt out with PROCESS_MODE_PAUSABLE.
	process_mode = Node.PROCESS_MODE_ALWAYS
	Terrain.begin(load("res://resources/map_data/standard.tres") as MapRecipe)
	_map = Terrain.map
	_build_environment()
	_build_lighting()
	_build_camera()
	_build_nav_region()
	_build_ground()
	_build_weather()
	_start_economy()
	_build_scenery()
	_build_settlements()
	_build_buildings_parent()
	_load_building_data()
	_build_hud()
	_build_placer()
	_build_horde_manager()
	_build_tower_system()
	_build_units()
	# After everything that acts on the abilities of placed buildings.
	_place_town_hall_at_start()
	_spawn_starting_units()
	_build_selection()
	_build_previews()
	_build_game_over_screen()
	_wire_signals()
	_hud.setup(
		_camera_rig, _placer, _selection, _horde_manager, _unit_manager, _training,
		_construction, _forestry, _upgrades, _unit_orders, BuildGrid.get_unique("town_hall")
	)
	if GameRun.is_debug:
		_build_debug_mode()
	_update_view_shift()
	get_viewport().size_changed.connect(_update_view_shift)

	# Initial navmesh bake after town hall is placed.
	NavManager.request_bake()


# ---------------------------------------------------------------------------
# Scene construction helpers
# ---------------------------------------------------------------------------

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.12, 0.18, 0.12, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.38, 0.35, 1.0)
	env.ambient_light_energy = 0.8

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _build_ground() -> void:
	_ground_material = ShaderMaterial.new()
	_ground_material.shader = preload("res://scripts/map/ground.gdshader")
	Terrain.drape(_ground_material)
	_paint_terrain()
	# Flat tiles that the shader lifts to the height of the ground, so that only what is
	# on screen is drawn. Strips along the edges reach one cell over them, and the
	# shader folds those down into the sides of the map.
	var middle := MAP_SIZE * 0.5
	for x: int in range(GROUND_TILE / 2, MAP_SIZE, GROUND_TILE):
		for y: int in range(GROUND_TILE / 2, MAP_SIZE, GROUND_TILE):
			var ground := _add_ground(Vector2(GROUND_TILE, GROUND_TILE), Vector2(x, y), GROUND_DETAIL)
			ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# Hills throw the same shadows with fewer points.
			var hills := _add_ground(Vector2(GROUND_TILE, GROUND_TILE), Vector2(x, y), 2)
			hills.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	for edge: float in [-0.5, MAP_SIZE + 0.5]:
		_add_ground(Vector2(MAP_SIZE + 2, 1), Vector2(middle, edge), GROUND_DETAIL)
		_add_ground(Vector2(1, MAP_SIZE + 2), Vector2(edge, middle), GROUND_DETAIL)


func _add_ground(size: Vector2, at: Vector2, detail: int) -> MeshInstance3D:
	var mesh := PlaneMesh.new()
	mesh.size = size
	mesh.subdivide_width = int(size.x) * detail - 1
	mesh.subdivide_depth = int(size.y) * detail - 1
	var ground := MeshInstance3D.new()
	ground.mesh = mesh
	ground.material_override = _ground_material
	ground.position = Vector3(at.x, 0.0, at.y)
	ground.extra_cull_margin = 12.0
	add_child(ground)
	return ground


## Hand the terrain to the ground's shader, one pixel per cell.
func _paint_terrain() -> void:
	_terrain_tint = Image.create(MAP_SIZE, MAP_SIZE, false, Image.FORMAT_RGBA8)
	_terrain_traits = Image.create(MAP_SIZE, MAP_SIZE, false, Image.FORMAT_RGF)
	for y: int in range(MAP_SIZE):
		for x: int in range(MAP_SIZE):
			_paint_cell(Vector2i(x, y))
	var tint := ImageTexture.create_from_image(_terrain_tint)
	var traits := ImageTexture.create_from_image(_terrain_traits)
	_ground_material.set_shader_parameter("terrain_tint", tint)
	_ground_material.set_shader_parameter("terrain_traits", traits)
	_ground_material.set_shader_parameter("map_size", float(MAP_SIZE))
	Terrain.cleared.connect(func(cells: Array[Vector2i]) -> void:
		for cell: Vector2i in cells:
			_paint_cell(cell)
		tint.update(_terrain_tint)
		traits.update(_terrain_traits))


func _paint_cell(cell: Vector2i) -> void:
	var type := _map.type_at(cell)
	var thing := _map.scenery_at(cell)
	var slide := 0.0 if thing != null and thing.covers_ground() else type.slide
	_terrain_tint.set_pixelv(cell, _map.color_at(cell))
	_terrain_traits.set_pixelv(cell, Color(slide, 1.0 if type.material.is_liquid else 0.0, 0.0))


func _build_weather() -> void:
	_weather = Weather.new()
	_weather.name = "Weather"
	_weather.recipe = load("res://resources/weather_data/standard.tres") as WeatherRecipe
	_weather.map = _map
	_weather.camera_rig = _camera_rig
	_weather.sun = _sun
	add_child(_weather)


func _start_economy() -> void:
	Economy.begin(_map)


func _build_scenery() -> void:
	var field := SceneryField.new()
	field.name = "Scenery"
	field.map = _map
	field.weather = _weather
	add_child(field)


func _build_settlements() -> void:
	var field := SettlementField.new()
	field.name = "Settlements"
	field.settlements = _map.settlements
	add_child(field)


func _build_lighting() -> void:
	_sun = DirectionalLight3D.new()
	_sun.name = "Sun"
	_sun.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	_sun.light_energy = 1.2
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 160.0
	add_child(_sun)


func _build_camera() -> void:
	_camera_rig = CameraRig.new()
	_camera_rig.name = "CameraRig"
	# Start the camera looking at map center, elevated.
	_camera_rig.position = Vector3(MAP_SIZE * 0.5, 0.0, MAP_SIZE * 0.5)
	_camera_rig.bounds = Rect2(0.0, 0.0, MAP_SIZE, MAP_SIZE)
	add_child(_camera_rig)


func _build_nav_region() -> void:
	var region := NavigationRegion3D.new()
	region.name = "NavRegion"

	var nav_mesh := NavigationMesh.new()
	# Agent sizes must be multiples of the navmesh cell size, because the bake
	# rounds them up. A radius of 0.3 became 0.5 and closed single-cell gaps.
	nav_mesh.cell_size = 0.25
	nav_mesh.cell_height = 0.25
	nav_mesh.agent_radius = 0.25
	nav_mesh.agent_height = 2.0

	region.navigation_mesh = nav_mesh
	add_child(region)

	# NavManager fills it.
	NavManager.register_nav_region(region)


func _build_buildings_parent() -> void:
	_buildings_parent = Node3D.new()
	_buildings_parent.name = "Buildings"
	add_child(_buildings_parent)


func _load_building_data() -> void:
	var paths: Array[String] = [
		"res://resources/building_data/stone_cutter.tres",
		"res://resources/building_data/forestry_station.tres",
		"res://resources/building_data/barracks.tres",
		"res://resources/building_data/juggernaut.tres",
		"res://resources/building_data/wall.tres",
		"res://resources/building_data/tower.tres",
		"res://resources/building_data/tower_2.tres",
		"res://resources/building_data/tower_3.tres",
		"res://resources/building_data/tower_4.tres",
		"res://resources/building_data/town_hall.tres",
		"res://resources/building_data/town_hall_2.tres",
		"res://resources/building_data/town_hall_3.tres",
	]
	for path: String in paths:
		var data: BuildingData = load(path) as BuildingData
		if data != null:
			_building_types.append(data)
		else:
			push_warning("main.gd: failed to load building data at " + path)


func _build_hud() -> void:
	_hud = HUD.new()
	_hud.name = "HUD"
	add_child(_hud)
	_hud.setup_buttons(_placeable_types(), _building_types)


## The buildings the player can place, in build menu order.
func _placeable_types() -> Array[BuildingData]:
	var next_levels: Array[BuildingData] = []
	for data: BuildingData in _building_types:
		next_levels.append_array(data.upgrades)
	return _building_types.filter(func(data: BuildingData) -> bool:
		return not data.unique and data not in next_levels)


func _build_placer() -> void:
	_placer = BuildingPlacer.new()
	_placer.name = "BuildingPlacer"
	_placer.camera = _camera_rig.get_camera()
	_placer.buildings_parent = _buildings_parent
	add_child(_placer)


## Place the Town Hall at map center automatically on start.
func _place_town_hall_at_start() -> void:
	if _building_types.is_empty():
		return
	var town_hall_data: BuildingData = null
	for d: BuildingData in _building_types:
		if d.id == "town_hall":
			town_hall_data = d
			break
	if town_hall_data == null:
		return

	# Center the 3x3 footprint on the map.
	var center_cell := Vector2i(
		MAP_SIZE / 2 - town_hall_data.footprint.x / 2,
		MAP_SIZE / 2 - town_hall_data.footprint.y / 2
	)
	# Force-place: no cost, just register directly.
	var node := _placer.build_node(town_hall_data, center_cell)
	_buildings_parent.add_child(node)
	BuildGrid.place_building(center_cell, town_hall_data.footprint, node, town_hall_data)


func _spawn_starting_units() -> void:
	var town_hall := BuildGrid.get_unique("town_hall")
	if town_hall == null:
		return
	var rally := _training.rally_of(town_hall)
	for data: UnitData in _map.recipe.starting_units:
		var unit := _unit_manager.spawn(data, rally, town_hall, rally)
		unit.position = unit.post
	_training.count_population()


func _build_horde_manager() -> void:
	_horde_manager = HordeManager.new()
	_horde_manager.name = "HordeManager"
	_horde_manager.process_mode = Node.PROCESS_MODE_PAUSABLE
	_horde_manager.wave_plan = WavePlan.create(
		load("res://resources/wave_data/standard.tres") as WaveSchedule, _map.run_seed, 1.0, 8
	)
	_horde_manager.map = _map
	_horde_manager.effects_parent = self
	add_child(_horde_manager)

	# Show where enemies come from.
	for settlement: Settlement in _map.settlements:
		var marker := Selection.make_outline(settlement.area.size, Selection.ENEMY_COLOR)
		marker.position = Vector3(settlement.center().x, 0.0, settlement.center().y)
		add_child(marker)

	_popups = LootPopups.new()
	_popups.name = "LootPopups"
	_popups.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_popups)
	_horde_manager.unit_looted.connect(_popups.show_loot)


func _build_tower_system() -> void:
	_tower_system = TowerSystem.new()
	_tower_system.name = "TowerSystem"
	_tower_system.process_mode = Node.PROCESS_MODE_PAUSABLE
	_tower_system.horde_manager = _horde_manager
	_tower_system.effects_parent = self
	add_child(_tower_system)


## The player's units, the buildings that train them and the ones that walk, and
## what constructs and upgrades buildings and clears forest.
func _build_units() -> void:
	_unit_manager = UnitManager.new()
	_unit_manager.name = "UnitManager"
	_unit_manager.process_mode = Node.PROCESS_MODE_PAUSABLE
	_unit_manager.horde_manager = _horde_manager
	_unit_manager.effects_parent = self
	add_child(_unit_manager)
	_horde_manager.unit_manager = _unit_manager

	_training = Training.new()
	_training.name = "Training"
	_training.process_mode = Node.PROCESS_MODE_PAUSABLE
	_training.unit_manager = _unit_manager
	add_child(_training)

	_walking_buildings = WalkingBuildings.new()
	_walking_buildings.name = "WalkingBuildings"
	_walking_buildings.process_mode = Node.PROCESS_MODE_PAUSABLE
	_walking_buildings.horde_manager = _horde_manager
	add_child(_walking_buildings)

	_construction = Construction.new()
	_construction.name = "Construction"
	_construction.process_mode = Node.PROCESS_MODE_PAUSABLE
	_construction.unit_manager = _unit_manager
	_construction.placer = _placer
	add_child(_construction)

	_forestry = Forestry.new()
	_forestry.name = "Forestry"
	_forestry.process_mode = Node.PROCESS_MODE_PAUSABLE
	_forestry.unit_manager = _unit_manager
	_forestry.training = _training
	add_child(_forestry)
	_forestry.felled.connect(_popups.show_loot)

	_upgrades = Upgrades.new()
	_upgrades.name = "Upgrades"
	_upgrades.process_mode = Node.PROCESS_MODE_PAUSABLE
	_upgrades.placer = _placer
	add_child(_upgrades)

	_history = BuildHistory.new()
	_history.name = "BuildHistory"
	_history.process_mode = Node.PROCESS_MODE_PAUSABLE
	_history.placer = _placer
	_history.construction = _construction
	_history.training = _training
	_history.unit_manager = _unit_manager
	_history.forestry = _forestry
	add_child(_history)


func _build_game_over_screen() -> void:
	_game_over_screen = GameOverScreen.new()
	_game_over_screen.name = "GameOverScreen"
	add_child(_game_over_screen)
	# Connect kill counter so the overlay knows total kills at game-end.
	_horde_manager.unit_killed.connect(_game_over_screen.record_kill)


func _build_selection() -> void:
	_selection = Selection.new()
	_selection.name = "Selection"
	_selection.camera = _camera_rig.get_camera()
	_selection.placer = _placer
	_selection.horde_manager = _horde_manager
	_selection.unit_manager = _unit_manager
	_selection.training = _training
	_selection.forestry = _forestry
	add_child(_selection)

	# After the selection, so that it hears of clicks first.
	_unit_orders = UnitOrders.new()
	_unit_orders.name = "UnitOrders"
	_unit_orders.camera = _camera_rig.get_camera()
	_unit_orders.placer = _placer
	_unit_orders.selection = _selection
	_unit_orders.unit_manager = _unit_manager
	_unit_orders.construction = _construction
	_unit_orders.forestry = _forestry
	add_child(_unit_orders)


## What the player sees while working out what to build.
func _build_previews() -> void:
	var joints := CornerJoints.new()
	joints.name = "CornerJoints"
	add_child(joints)

	var placement := PlacementPreview.new()
	placement.name = "PlacementPreview"
	placement.camera = _camera_rig.get_camera()
	placement.placer = _placer
	add_child(placement)

	_route_preview = RoutePreview.new()
	_route_preview.name = "RoutePreview"
	_route_preview.camera = _camera_rig.get_camera()
	_route_preview.placer = _placer
	_route_preview.horde_manager = _horde_manager
	_route_preview.walking_buildings = _walking_buildings
	_route_preview.construction = _construction
	add_child(_route_preview)


func _build_debug_mode() -> void:
	_debug_mode = DebugMode.new()
	_debug_mode.name = "DebugMode"
	_debug_mode.camera = _camera_rig.get_camera()
	_debug_mode.placer = _placer
	_debug_mode.hud = _hud
	_debug_mode.horde_manager = _horde_manager
	_debug_mode.route_preview = _route_preview
	add_child(_debug_mode)


func _wire_signals() -> void:
	_hud.build_requested.connect(_on_build_requested)
	_hud.train_requested.connect(_on_train_requested)
	_hud.upgrade_requested.connect(_on_upgrade_requested)
	_hud.order_requested.connect(_on_order_requested)
	_unit_orders.refused.connect(
		func(reason: String) -> void: _hud.show_message(reason, UiArt.RED))
	_unit_orders.aiming_stopped.connect(_hud.clear_message)
	_upgrades.upgraded.connect(_on_upgraded)
	_forestry.clearing_started.connect(_on_clearing_started)
	_forestry.clearing_finished.connect(_on_clearing_finished)
	_hud.cancel_training_requested.connect(_on_cancel_training_requested)
	_hud.demolish_requested.connect(_on_demolish_requested)
	_hud.cancel_requested.connect(_on_cancel_requested)
	_hud.pause_requested.connect(_toggle_pause)
	_hud.location_picked.connect(_camera_rig.go_to)
	_hud.restart_requested.connect(
		func(run_seed: int) -> void: GameRun.restart(get_tree(), run_seed))
	_hud.menu_requested.connect(func() -> void: GameRun.open_menu(get_tree()))
	_camera_rig.right_clicked.connect(_on_right_clicked)
	_selection.changed.connect(_on_selection_changed)
	_placer.building_placed.connect(_on_building_placed)
	_placer.building_removed.connect(_on_building_removed)
	_placer.removal_finished.connect(_on_removal_finished)
	_placer.placement_cancelled.connect(_hud.clear_message)
	_placer.placement_refused.connect(_on_placement_refused)
	_horde_manager.wave_started.connect(_on_wave_started)
	_horde_manager.all_waves_completed.connect(_on_all_waves_completed)
	_horde_manager.core_destroyed.connect(_on_core_destroyed)


# ---------------------------------------------------------------------------
# Signal handlers
# ---------------------------------------------------------------------------

func _on_build_requested(data: BuildingData) -> void:
	_hud.open_category(data.category)
	_placer.start_placement(data)
	var hint := "Drag to place a line of walls. Hold Shift to turn a corner." if data.id == "wall" else "Click to place the %s." % data.display_name
	var extract := ExtractAbility.of(data)
	if extract != null:
		hint = "Place the %s next to %s." % [
			data.display_name, "rocks" if extract.resource == Economy.STONE else "trees"
		]
	var missing := Economy.missing(data.cost)
	if not missing.is_empty():
		hint = "Not enough %s for a %s yet." % [" or ".join(missing), data.display_name]
	_hud.show_message(hint + " Right-click to stop.", UiArt.GOLD, true)


func _on_selection_changed() -> void:
	_placer.selected_buildings = _selection.buildings
	# Its actions take the place of the build menu's page. Losing one of several units,
	# or adding some, leaves an open page alone.
	var has_units := _selection.own_unit != null
	if _hud.is_building_selected() or (has_units and not _had_units):
		_hud.close_build_menu()
	_had_units = has_units


func _on_train_requested(data: UnitData) -> void:
	# Of several buildings, the one with the shortest queue takes it.
	var trainer := _selection.building
	for other: Node3D in _selection.buildings:
		if _training.queue_of(other).size() < _training.queue_of(trainer).size():
			trainer = other
	var refusal := _training.order(trainer, data)
	if refusal != "":
		_hud.show_message(refusal, UiArt.RED)


## Attack and Move wait for a click on the map. The others are done at once.
func _on_order_requested(command: UnitOrders.Command) -> void:
	if _debug_mode != null:
		_debug_mode.stop_placing()
	if _unit_orders.give(command) and _unit_orders.is_aiming():
		var hint := "Click where to go."
		if command == UnitOrders.Command.ATTACK:
			hint = "Click a zombie, or a spot to fight your way to."
		_hud.show_message(hint + " Right-click to stop.", UiArt.GOLD, true)


## Upgrade every selected building that isn't being upgraded yet, as far as the
## resources go. If all of them are, stop that.
func _on_upgrade_requested() -> void:
	var waiting := _selection.buildings.filter(
		func(building: Node3D) -> bool: return not _upgrades.is_upgrading(building))
	if waiting.is_empty():
		var refund: Dictionary = {}
		for building: Node3D in _selection.buildings:
			refund = Economy.sum(refund, _upgrades.cancel(building))
		_hud.show_message("Upgrade stopped. Returned %s." % Economy.describe(refund))
		return
	var started := 0
	for building: Node3D in waiting:
		var refusal := _upgrades.order(building, (building.get_meta("building_data") as BuildingData).upgrades[0])
		if refusal != "":
			if started > 0:
				refusal = "Upgrading %d of %d. %s" % [started, waiting.size(), refusal]
			_hud.show_message(refusal, UiArt.RED)
			return
		started += 1


func _on_upgraded(_building: Node3D, data: BuildingData) -> void:
	if not _placer.is_placing():
		_hud.show_message("%s is ready." % data.display_name)


func _on_clearing_started(building: Node3D) -> void:
	if _forestry.woodcutters_of(building) == 0 and _training.queue_of(building).is_empty():
		_hud.show_message("Train a Woodcutter to clear this forest.")
	else:
		_hud.show_message("Woodcutters will clear the forest around the flag.")


func _on_clearing_finished(_building: Node3D) -> void:
	if not _placer.is_placing():
		_hud.show_message("The forest around the flag is cleared.")


func _on_cancel_training_requested(index: int) -> void:
	_training.cancel(_selection.building, index)


func _on_demolish_requested() -> void:
	_placer.remove(_selection.buildings)


## Take back the last building, line of walls or removal, or do it again. A line that
## is still being dragged is only given up.
func _on_undo_requested(redo: bool) -> void:
	if _placer.is_drawing_line():
		_placer.cancel_step()
		return
	var result := _history.redo() if redo else _history.undo()
	_hud.show_message(result[1], UiArt.GOLD if result[0] else UiArt.RED)


## Go back one step: the wall line or box being dragged, an order waiting for a click,
## placing, the build menu's page, the build menu of selected workers, and finally the
## selection.
func _on_cancel_requested() -> void:
	if _selection.is_drawing_box():
		_selection.cancel_box()
	elif _unit_orders.is_aiming():
		_unit_orders.stop_aiming()
	elif _placer.is_placing():
		_placer.cancel_step()
	elif _hud.is_category_open():
		_hud.close_category()
	elif _hud.is_build_menu_of_units():
		_hud.close_build_menu()
	else:
		_selection.clear()


## A right click on the map, without dragging. It sends off the selected buildings
## that can walk, or else moves the flags of those that train units. For selected units,
## see UnitOrders.
func _on_right_clicked(screen_pos: Vector2) -> void:
	if _debug_mode != null and _debug_mode.is_placing():
		_debug_mode.stop_placing()
	elif _unit_orders.is_aiming():
		_unit_orders.stop_aiming()
	elif _placer.is_placing():
		_placer.cancel_step()
	elif _selection.building != null:
		var camera := _camera_rig.get_camera()
		var at: Variant = Terrain.pick(
			camera.project_ray_origin(screen_pos), camera.project_ray_normal(screen_pos)
		)
		if at == null:
			return
		var walkers: Array[Node3D] = []
		for building: Node3D in _selection.buildings:
			if not BuildGrid.is_site(building) and MoveAbility.of(building.get_meta("building_data")) != null:
				walkers.append(building)
		if not walkers.is_empty():
			var refusal := _walking_buildings.order_all(walkers, at)
			if refusal != "":
				_hud.show_message(refusal, UiArt.RED)
			return
		for building: Node3D in _selection.buildings:
			_training.set_rally(building, at)   # does nothing for the others
	elif _selection.own_unit != null:
		_unit_orders.right_click(screen_pos)


func _on_building_placed(_node: Node3D, _data: BuildingData, _cell: Vector2i) -> void:
	if _construction.worker_count() == 0:
		_hud.show_message("You have no workers. Train one at the Town Hall.", UiArt.RED, true)


func _on_building_removed(node: Node3D, data: BuildingData, refund: Dictionary) -> void:
	var returned := Economy.sum(refund, _training.close(node))
	returned = Economy.sum(returned, _upgrades.cancel(node))
	_removed_names.append(data.display_name)
	_removal_refund = Economy.sum(_removal_refund, returned)


func _on_removal_finished() -> void:
	if _removed_names.is_empty():
		return
	var what := _removed_names[0]
	if _removed_names.size() > 1:
		what = "%d buildings" % _removed_names.size()
	_hud.show_message("%s removed. Returned %s." % [what, Economy.describe(_removal_refund)])
	_removed_names.clear()
	_removal_refund = {}


func _on_placement_refused(reason: String) -> void:
	_hud.show_message(reason, UiArt.RED, true)


func _on_wave_started(index: int, size: int) -> void:
	if not _placer.is_placing():
		_hud.show_message("Wave %d: %d zombies approaching!" % [index + 1, size], UiArt.RED)


## Keep the camera's subject in the middle of the part of the window that the
## interface leaves open.
func _update_view_shift() -> void:
	var height := get_viewport().get_visible_rect().size.y
	_camera_rig.view_shift = (HUD.covered_bottom() - HUD.covered_top()) / height


func _on_all_waves_completed() -> void:
	_final_wave_done = true
	_check_win_condition()


func _on_core_destroyed() -> void:
	if _game_over_screen == null:
		return
	_freeze_for_game_over()
	var wave_index: int = 0
	if _horde_manager != null and _horde_manager.get_wave_spawner() != null:
		wave_index = _horde_manager.get_wave_spawner().current_wave_index()
	_game_over_screen.show_defeat(wave_index)


## Poll for the win condition (called from _process and after final wave signal).
func _check_win_condition() -> void:
	if not _final_wave_done or _win_shown or GameRun.is_debug:
		return
	if _horde_manager != null and _horde_manager.all_units_dead():
		_win_shown = true
		if _game_over_screen != null:
			_freeze_for_game_over()
			var wave_index: int = 0
			if _horde_manager.get_wave_spawner() != null:
				wave_index = _horde_manager.get_wave_spawner().current_wave_index()
			_game_over_screen.show_victory(wave_index)


## Stop camera, building and pause input too once the run has ended.
## The game-over screen has its own process mode and stays clickable.
func _freeze_for_game_over() -> void:
	_placer.cancel_placement()
	_selection.cancel_box()
	_unit_orders.stop_aiming()
	process_mode = Node.PROCESS_MODE_PAUSABLE
	# The interface stops here too, so let it show the final state first.
	_hud.refresh.call_deferred()


## Stop or resume time. Building and camera controls work either way.
func _toggle_pause() -> void:
	var paused := not get_tree().paused
	get_tree().paused = paused
	_hud.set_paused(paused)


func _process(delta: float) -> void:
	_grid_shown = move_toward(_grid_shown, 1.0 if _route_preview.is_planning() else 0.0, delta * 6.0)
	_ground_material.set_shader_parameter("planning", _grid_shown)

	# Poll win condition: only after final wave, not yet won, core still alive.
	if _final_wave_done and not _win_shown and _horde_manager != null and not _horde_manager._core_dead:
		_check_win_condition()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_pause"):
		_toggle_pause()
		return

	# Ctrl+Z, and Ctrl+Y or Ctrl+Shift+Z.
	if event is InputEventKey and event.pressed and event.is_command_or_control_pressed():
		if not event.echo and event.keycode in [KEY_Z, KEY_Y]:
			_on_undo_requested(event.keycode == KEY_Y or event.shift_pressed)
			return

	if event.is_action_pressed("build_cancel"):
		_on_cancel_requested()
		return

	# The number keys press the build menu's buttons.
	for i: int in range(HUD.BUILD_SLOTS):
		if event.is_action_pressed("build_%d" % (i + 1)):
			_hud.press_build_slot(i)
			return

	# So do the letters of the selected building's actions.
	if _hud.are_actions_open():
		for action: EntityData in _hud.selected_actions():
			if _is_hotkey(event, action.hotkey if action is UnitData else HUD.UPGRADE_KEY):
				_hud.press_action(action)
				return

	# And those of the selected units' orders.
	if _hud.are_orders_open():
		for order: Array in HUD.UNIT_ORDERS:
			if _is_hotkey(event, order[2]):
				_on_order_requested(order[0])
				return

	# A building's letter works on every page, but not while a building is selected.
	if not _hud.is_building_selected():
		for data: BuildingData in _placeable_types():
			if _is_hotkey(event, data.hotkey):
				_on_build_requested(data)
				return

	# N: toggle navmesh debug overlay.
	if event.is_action_pressed("debug_nav"):
		_nav_debug_visible = not _nav_debug_visible
		_toggle_nav_debug(_nav_debug_visible)


func _is_hotkey(event: InputEvent, letter: String) -> bool:
	if letter == "" or not event is InputEventKey:
		return false
	var key := event as InputEventKey
	return key.pressed and not key.echo and key.keycode == OS.find_keycode_from_string(letter)


## Toggle NavigationServer navigation debug rendering.
func _toggle_nav_debug(enabled: bool) -> void:
	# Godot 4.3: NavigationServer3D.set_debug_enabled() controls debug rendering.
	# This requires the project to have navigation debug enabled in ProjectSettings
	# (debug/navigation/enable_edge_lines etc.) OR we can set it via server directly.
	NavigationServer3D.set_debug_enabled(enabled)
	_hud.show_message("Navmesh debug: %s. [N] to toggle." % ("ON" if enabled else "OFF"))
