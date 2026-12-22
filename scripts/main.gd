## main.gd — root script, assembles the scene programmatically.
## Constructs: ground, lighting, environment, camera rig,
## NavigationRegion3D, buildings parent, HUD, and BuildingPlacer.
extends Node3D

const MAP_SIZE: int = 64
const GROUND_Y: float = 0.0

# Building data resources loaded from .tres files.
var _building_types: Array[BuildingData] = []

# Node references set during _ready().
var _camera_rig: CameraRig = null
var _buildings_parent: Node3D = null
var _placer: BuildingPlacer = null
var _hud: HUD = null
var _nav_region: NavigationRegion3D = null
var _horde_manager: HordeManager = null
var _tower_system: TowerSystem = null
var _game_over_screen: GameOverScreen = null

# Debug nav visibility toggle.
var _nav_debug_visible: bool = false

# Win condition tracking.
var _final_wave_done: bool = false
var _win_shown: bool = false


func _ready() -> void:
	# Camera, building and HUD keep working while time is stopped. They inherit
	# this mode; the simulation nodes opt out with PROCESS_MODE_PAUSABLE.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_environment()
	_build_lighting()
	_build_camera()
	# Nav region must exist before ground and buildings are added,
	# because both are parented under it for navmesh parsing.
	_build_nav_region()
	_build_ground()       # added as child of _nav_region
	_build_buildings_parent()
	_load_building_data()
	_build_hud()
	_build_placer()
	_place_town_hall_at_start()
	_build_horde_manager()
	_build_tower_system()
	_build_game_over_screen()
	_wire_signals()
	_setup_hud_horde_refs()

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
	# StaticBody3D parented under the NavigationRegion3D so the navmesh
	# bake parser (SOURCE_GEOMETRY_ROOT_NODE_CHILDREN) includes it as
	# the walkable surface. Buildings are also under nav_region.
	var ground_body := StaticBody3D.new()
	ground_body.name = "Ground"

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(MAP_SIZE, 0.2, MAP_SIZE)
	col.shape = shape
	# Ground top surface at Y=0; box center at Y=-0.1.
	ground_body.position = Vector3(MAP_SIZE * 0.5, -0.1, MAP_SIZE * 0.5)
	col.position = Vector3.ZERO
	ground_body.add_child(col)

	# Visual mesh.
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(MAP_SIZE, 0.2, MAP_SIZE)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.22, 0.30, 0.18, 1.0)
	mi.mesh = mesh
	mi.material_override = mat
	ground_body.add_child(mi)

	# Parent under nav region so it's included in navmesh bake source geometry.
	_nav_region.add_child(ground_body)


func _build_lighting() -> void:
	var light := DirectionalLight3D.new()
	light.name = "Sun"
	light.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	light.light_energy = 1.2
	light.shadow_enabled = true
	add_child(light)


func _build_camera() -> void:
	_camera_rig = CameraRig.new()
	_camera_rig.name = "CameraRig"
	# Start the camera looking at map center, elevated.
	_camera_rig.position = Vector3(MAP_SIZE * 0.5, 0.0, MAP_SIZE * 0.5)
	_camera_rig.bounds = Rect2(0.0, 0.0, MAP_SIZE, MAP_SIZE)
	add_child(_camera_rig)


func _build_nav_region() -> void:
	_nav_region = NavigationRegion3D.new()
	_nav_region.name = "NavRegion"

	var nav_mesh := NavigationMesh.new()
	# Agent sizes must be multiples of the navmesh cell size, because the bake
	# rounds them up. A radius of 0.3 became 0.5 and closed single-cell gaps.
	nav_mesh.cell_size = 0.25
	nav_mesh.cell_height = 0.25
	nav_mesh.agent_radius = 0.25
	nav_mesh.agent_height = 2.0
	nav_mesh.agent_max_climb = 0.5
	nav_mesh.agent_max_slope = 45.0
	# Parse mode: include static body colliders so buildings carve the navmesh.
	nav_mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	# Use the NavigationRegion3D's own subtree as the source.
	nav_mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN

	_nav_region.navigation_mesh = nav_mesh
	add_child(_nav_region)

	# Tell NavManager about the region.
	NavManager.register_nav_region(_nav_region)


func _build_buildings_parent() -> void:
	_buildings_parent = Node3D.new()
	_buildings_parent.name = "Buildings"
	# Buildings must be children of the NavigationRegion3D for the navmesh parser
	# to find them as static colliders.
	_nav_region.add_child(_buildings_parent)


func _load_building_data() -> void:
	# Town Hall last: it's auto-placed and unique, so hotkeys 1-3 map to the
	# buildings the player actually places (Gatherer, Wall, Tower).
	var paths: Array[String] = [
		"res://resources/building_data/gatherer.tres",
		"res://resources/building_data/wall.tres",
		"res://resources/building_data/tower.tres",
		"res://resources/building_data/town_hall.tres",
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
	_hud.setup_buttons(_building_types)


func _build_placer() -> void:
	_placer = BuildingPlacer.new()
	_placer.name = "BuildingPlacer"
	_placer.camera = _camera_rig.get_camera()
	_placer.ground_plane = Plane(Vector3.UP, 0.0)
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
	# Force-place: no supply cost, just register directly.
	var node := _placer.build_node(town_hall_data, center_cell)
	_buildings_parent.add_child(node)
	BuildGrid.place_building(center_cell, town_hall_data.footprint, node, town_hall_data)


func _build_horde_manager() -> void:
	_horde_manager = HordeManager.new()
	_horde_manager.name = "HordeManager"
	_horde_manager.process_mode = Node.PROCESS_MODE_PAUSABLE
	_horde_manager.wave_schedule = load("res://resources/wave_data/standard.tres") as WaveSchedule
	add_child(_horde_manager)


func _build_tower_system() -> void:
	_tower_system = TowerSystem.new()
	_tower_system.name = "TowerSystem"
	_tower_system.process_mode = Node.PROCESS_MODE_PAUSABLE
	_tower_system.horde_manager = _horde_manager
	# BuildingPlacer is NOT an autoload — pass the instance before add_child
	# so TowerSystem._ready() can connect its signals.
	_tower_system.building_placer = _placer
	# Beam meshes are parented outside the NavRegion subtree (same logic as HordeManager MMI).
	_tower_system.beam_parent = self
	add_child(_tower_system)


func _build_game_over_screen() -> void:
	_game_over_screen = GameOverScreen.new()
	_game_over_screen.name = "GameOverScreen"
	add_child(_game_over_screen)
	# Connect kill counter so the overlay knows total kills at game-end.
	_horde_manager.unit_killed.connect(_game_over_screen.record_kill)


## Wire the HUD's horde refs after HordeManager and WaveSpawner are ready.
## WaveSpawner is a child of HordeManager built in its _ready().
func _setup_hud_horde_refs() -> void:
	var town_hall_node: Node3D = BuildGrid.get_unique("town_hall")
	var town_hall_data: BuildingData = null
	for d: BuildingData in _building_types:
		if d.id == "town_hall":
			town_hall_data = d
			break
	if town_hall_node == null or town_hall_data == null:
		push_warning("main.gd: _setup_hud_horde_refs — town hall not found; skipping HUD setup")
		return
	# _spawner is a private field on HordeManager; we expose it via a typed accessor.
	_hud.setup_horde_refs(
		_horde_manager,
		_horde_manager.get_wave_spawner(),
		town_hall_node,
		town_hall_data
	)


func _wire_signals() -> void:
	_hud.build_requested.connect(_on_build_requested)
	_placer.building_placed.connect(_on_building_placed)
	_placer.building_removed.connect(_on_building_removed)
	_placer.placement_cancelled.connect(_on_placement_cancelled)
	_horde_manager.wave_started.connect(_on_wave_started)
	_horde_manager.all_waves_completed.connect(_on_all_waves_completed)
	_horde_manager.core_destroyed.connect(_on_core_destroyed)


# ---------------------------------------------------------------------------
# Signal handlers
# ---------------------------------------------------------------------------

func _on_build_requested(data: BuildingData) -> void:
	# Skip Town Hall — it's auto-placed and unique.
	if data.unique and BuildGrid.is_unique_placed(data.id):
		_hud.set_hint("Town Hall already placed.")
		return
	_placer.start_placement(data)
	var idx: int = _building_types.find(data)
	_hud.set_active_button(idx)
	_hud.set_hint("Placing %s (cost %d). Left-click to place, Right-click/Esc to cancel. Hover + [Del] to remove." % [data.display_name, data.cost])


func _on_building_placed(_node: Node3D, data: BuildingData, _cell: Vector2i) -> void:
	_hud.set_hint("Placed %s. Select next building or press Esc." % data.display_name)


func _on_building_removed(_node: Node3D, data: BuildingData) -> void:
	_hud.set_hint("Removed %s (refunded %d Supply)." % [data.display_name, data.cost])


func _on_placement_cancelled() -> void:
	_hud.clear_active_button()
	_hud.set_hint("Select a building to place. [N] toggle navmesh debug.")


func _on_wave_started(index: int, size: int) -> void:
	_hud.set_hint("Wave %d incoming — %d zombies!" % [index + 1, size])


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
	if not _final_wave_done or _win_shown:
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
	process_mode = Node.PROCESS_MODE_PAUSABLE


## Stop or resume time. Building and camera controls work either way.
func _toggle_pause() -> void:
	var paused := not get_tree().paused
	get_tree().paused = paused
	_hud.set_paused(paused)


func _process(_delta: float) -> void:
	# Poll win condition: only after final wave, not yet won, core still alive.
	if _final_wave_done and not _win_shown and _horde_manager != null and not _horde_manager._core_dead:
		_check_win_condition()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_pause"):
		_toggle_pause()
		return

	# Hotkeys 1-4 for buildings.
	for i: int in range(min(_building_types.size(), 4)):
		if Input.is_action_just_pressed("build_%d" % (i + 1)):
			_on_build_requested(_building_types[i])
			return

	# N: toggle navmesh debug overlay.
	if Input.is_action_just_pressed("debug_nav"):
		_nav_debug_visible = not _nav_debug_visible
		_toggle_nav_debug(_nav_debug_visible)


## Toggle NavigationServer navigation debug rendering.
func _toggle_nav_debug(enabled: bool) -> void:
	# Godot 4.3: NavigationServer3D.set_debug_enabled() controls debug rendering.
	# This requires the project to have navigation debug enabled in ProjectSettings
	# (debug/navigation/enable_edge_lines etc.) OR we can set it via server directly.
	NavigationServer3D.set_debug_enabled(enabled)
	_hud.set_hint("Navmesh debug: %s  [N] to toggle." % ("ON" if enabled else "OFF"))
