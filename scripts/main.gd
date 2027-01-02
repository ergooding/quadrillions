## main.gd — root script, assembles the scene programmatically.
## Constructs: map, ground, lighting, environment, camera rig,
## NavigationRegion3D, buildings parent, HUD, and BuildingPlacer.
extends Node3D

const QUARTERMASTER: Speaker = preload("res://resources/speakers/quartermaster.tres")
const MAP_SIZE: int = BuildGrid.GRID_SIZE
## Pressing a group's number again within this many milliseconds looks at it.
const DOUBLE_PRESS_TIME: int = 400
## Milliseconds in which taking out an element has to be asked for again.
const CLEARING_TIME: int = 3000
## Seconds of play between two games that save themselves.
const AUTOSAVE_TIME: float = 300.0
## A game that was saved this many seconds of play ago is as good as the one that is running.
const JUST_SAVED: float = 5.0

## Turn what is being placed against the clock and with it. Walls use these letters for shapes.
const TURN_LEFT_KEY: Key = KEY_Q
const TURN_RIGHT_KEY: Key = KEY_E

## What the player can build, in build menu order, and the Town Hall. Their data files name
## what they can be upgraded to.
const BUILDINGS: Array[String] = [
	"habitat", "stone_cutter", "forestry_station", "market", "laboratory", "masons_cloister", "launch_pad", "elevator",
	"forward_base",
	"barracks", "trajectory_chapel", "factory", "juggernaut",
	"wall", "tower", "scatter_tower", "mortar", "gazer",
	"town_hall",
]

## What this run is about.
var _setup: RunSetup = null

var _building_types: Array[BuildingData] = []

# Node references set during _ready().
var _camera_rig: CameraRig = null
var _buildings_parent: Node3D = null
var _placer: BuildingPlacer = null
var _build_area: BuildArea = null
var _hud: HUD = null
var _selection: Selection = null
var _unit_orders: UnitOrders = null
var _horde_manager: HordeManager = null
var _tower_system: TowerSystem = null
var _unit_manager: UnitManager = null
var _looks: BuildingLooks = null
var _training: Training = null
var _walking_buildings: WalkingBuildings = null
var _construction: Construction = null
var _forestry: Forestry = null
var _gathering: Gathering = null
var _upgrades: Upgrades = null
var _improvements: Improvements = null
## The buildings that are about to lose their element, and until when that can be said again.
var _clearing: Array = []
var _clearing_until: int = 0
var _repairs: Repairs = null
var _powers: BuildingPowers = null
var _elevators: Elevators = null
var _lowering: Lowering = null
var _research: Research = null
var _government: Government = null
var _orbit: Orbit = null
var _mission: Mission = null
var _fire: Fire = null
var _history: BuildHistory = null
var _map: MapData = null
var _popups: LootPopups = null
var _game_over_screen: GameOverScreen = null
var _stats: RunStats = RunStats.new()
var _route_preview: RoutePreview = null
## Only there in debug mode.
var _debug_mode: DebugMode = null
## Only there in the tutorial of a campaign.
var _tutorial: Tutorial = null
var _ground_material: ShaderMaterial = null
## The terrain as the ground's shader gets it, one pixel per cell.
var _terrain_tint: Image = null
var _terrain_traits: Image = null
## How many cells it is to the nearest shore. See _shore_image.
var _shore: Image = null
var _sun: DirectionalLight3D = null
var _weather: Weather = null
var _crowd_shade: CrowdShade = null
var _fluids: Fluids = null
var _shots: Shots = null
var _vision: Vision = null
var _finds: Finds = null
var _recorder: FightRecorder = null
var _sound: BattleSound = null

# How far the build grid has faded in, from 0 to 1.
var _grid_shown: float = 0.0

# Debug nav visibility toggle.
var _nav_debug_visible: bool = false

# What is being demolished right now, for the message about it.
var _removed_names: PackedStringArray = []
var _removal_refund: Dictionary = {}

var _is_over: bool = false

## The run that is being loaded, as _describe_run put it together, or empty. SaveLinks knows who
## is who in it.
var _saved: Dictionary = {}
var _links: SaveLinks = null
## True once everything is there, so that it can be saved.
var _is_ready: bool = false
## Seconds that time has passed in this run, and how many of them there were at the last save.
var _played: float = 0.0
var _saved_at: float = 0.0
var _autosave_at: float = AUTOSAVE_TIME

## The group that was selected last with its number, and when, in milliseconds.
var _last_number: int = -1
var _last_number_at: int = 0

## Whether units were selected before the last change of the selection.
var _had_units: bool = false


func _ready() -> void:
	# Camera, building and HUD keep working while time is stopped. They inherit
	# this mode; the simulation nodes opt out with PROCESS_MODE_PAUSABLE.
	process_mode = Node.PROCESS_MODE_ALWAYS
	if GameRun.setup == null:
		GameRun.setup = RunSetup.skirmish(Terrain.next_seed)
	_setup = GameRun.setup
	_saved = GameRun.saved
	GameRun.saved = {}
	_links = SaveLinks.new()
	if _setup.run_seed > 0:
		Terrain.next_seed = _setup.run_seed
	var at := Telemetry.now()
	# Read again for every run, so that a change to them needs no new start of the game.
	CombatTables.apply()
	Handbook.forget()
	at = Telemetry.note("start: combat tables", at)
	if _is_loading():
		Terrain.begin_on(MapData.restored(_saved["map"]))
	else:
		Terrain.begin(_setup.world_type.map_recipe, _setup.civilization, _setup.settlements)
	at = Telemetry.note("start: map", at)
	_map = Terrain.map
	_build_environment()
	_build_lighting()
	_build_camera()
	_build_weather()
	at = Telemetry.note("start: weather", at)
	_load_building_data()
	var picks_landing := _setup.picks_landing and not _is_loading()
	var circle := Vector2i.ZERO
	var fog: FogLook = null
	if picks_landing:
		set_process(false)
		set_process_unhandled_input(false)
		fog = _cover_map()
		_weather.hides_clouds = true
		var circle_screen := _build_circle_screen()
		circle = await circle_screen.dropped
		at = Telemetry.now()
		# Everything below may read what lives and lies on the map.
		Terrain.settle_around(circle)
		at = Telemetry.note("start: natives around the circle", at)
		circle_screen.queue_free()
		_weather.hides_clouds = false
	if _has_fog() and not _is_loading():
		for settlement: Settlement in _map.settlements:
			settlement.is_revealed = false
		for territory: Territory in _map.territories:
			territory.is_known = false
	_build_nav_region()
	at = Telemetry.note("start: open ground for the navmesh", at)
	_build_ground()
	at = Telemetry.note("start: ground", at)
	_start_economy()
	_build_scenery()
	at = Telemetry.note("start: scenery", at)
	# Everything from here on may ask where the Town Hall is.
	var landing: LandingScreen = null
	var known_before: Array[Rect2i] = []
	var facing := 0
	if picks_landing:
		landing = _build_landing(circle)
		known_before = landing.zone.revealed()
		var known := Vision.picture_of(known_before, Vision.IN_SIGHT)
		fog.change_to(ImageTexture.create_from_image(known), known.get_data())
		Terrain.land_at(await landing.landed)
		facing = landing.facing
	at = Telemetry.now()
	_build_buildings_parent()
	_build_hud()
	_build_placer()
	at = Telemetry.note("start: interface", at)
	_build_horde_manager()
	at = Telemetry.note("start: natives and their ground", at)
	_build_tower_system()
	_build_units()
	_build_vision(known_before)
	_build_finds()
	_build_settlements()
	_build_progress()
	_build_fire()
	# After everything that acts on the abilities of placed buildings.
	if _is_loading():
		_restore_run()
	else:
		_place_town_hall_at_start(facing)
	if landing != null:
		landing.queue_free()
		fog.queue_free()
		set_process(true)
		set_process_unhandled_input(true)
	if not _is_loading():
		_spawn_starting_units()
	_build_selection()
	_build_previews()
	_build_territories()
	_build_game_over_screen()
	_wire_signals()
	_hud.setup(
		_camera_rig, _placer, _selection, _horde_manager, _unit_manager, _training,
		_construction, _forestry, _gathering, _upgrades, _improvements, _unit_orders,
		BuildGrid.get_unique("town_hall")
	)
	_hud.setup_progress(
		_repairs, _elevators, _lowering, _research, _government, _orbit, _tower_system,
		_mission if not GameRun.is_debug else null
	)
	_hud.setup_vision(_vision, _route_preview)
	_hud.setup_fire(_fire.bodies)
	if GameRun.is_debug:
		_build_debug_mode()
	if _setup.tutorial() != null and not GameRun.is_debug:
		_build_tutorial()
	_update_view_shift()
	get_viewport().size_changed.connect(_update_view_shift)

	# Initial navmesh bake after town hall is placed.
	NavManager.request_bake()
	if _is_loading():
		_show_restored_run()
	_build_recorder()
	_build_sound()
	Telemetry.note("start: all else", at)
	_watch_performance()
	_is_ready = true
	if not CombatTables.problems.is_empty():
		_hud.show_message("Combat tables: " + CombatTables.problems[0], UiArt.RED, true)


## Have Telemetry measure every system that is a child of this node by now.
func _watch_performance() -> void:
	Telemetry.watch(self, {
		"map": MAP_SIZE, "seed": _map.run_seed, "world": _setup.title, "debug": GameRun.is_debug,
	}, func() -> Dictionary: return {
		"natives": _horde_manager.units.size(),
		"units": _unit_manager.units.size(),
		"buildings": BuildGrid.standing_buildings().size(),
		"zoom": roundi(_camera_rig.get_camera().global_position.distance_to(_camera_rig.position)),
	})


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
	add_child(Outlines.new())


func _build_ground() -> void:
	_ground_material = ShaderMaterial.new()
	_ground_material.shader = preload("res://scripts/map/ground.gdshader")
	_ground_material.set_shader_parameter("painted", preload("res://resources/textures/ground.png"))
	Terrain.drape(_ground_material)
	# Wind and rain show on the water.
	_weather.follow(_ground_material)
	_paint_terrain()
	var field := GroundField.new()
	field.name = "Ground"
	field.material = _ground_material
	field.shore = _shore
	add_child(field)


## Hand the terrain to the ground's shader, one pixel per cell.
func _paint_terrain() -> void:
	_terrain_tint = Image.create(MAP_SIZE, MAP_SIZE, false, Image.FORMAT_RGBA8)
	_terrain_traits = Image.create(MAP_SIZE, MAP_SIZE, false, Image.FORMAT_RGBAF)
	for y: int in range(MAP_SIZE):
		for x: int in range(MAP_SIZE):
			_paint_cell(Vector2i(x, y))
	_shore = _shore_image()
	var tint := ImageTexture.create_from_image(_terrain_tint)
	var traits := ImageTexture.create_from_image(_terrain_traits)
	_ground_material.set_shader_parameter("terrain_tint", tint)
	_ground_material.set_shader_parameter("terrain_traits", traits)
	_ground_material.set_shader_parameter("shore", ImageTexture.create_from_image(_shore))
	_ground_material.set_shader_parameter("water_drop", Terrain.WATER_DROP)
	_ground_material.set_shader_parameter(
		"wadeable", (load("res://resources/travel/giant.tres") as Travel).wades)
	_ground_material.set_shader_parameter("ground_tint", _setup.world_type.ground_tint)
	_ground_material.set_shader_parameter("map_size", float(MAP_SIZE))
	Terrain.cleared.connect(func(cells: Array[Vector2i]) -> void:
		for cell: Vector2i in cells:
			_paint_cell(cell)
		tint.update(_terrain_tint)
		traits.update(_terrain_traits))


## How many cells it is to the nearest shore: above 0 in water, and below it on land.
func _shore_image() -> Image:
	var is_water := _map.water_cells()
	var to_land := MapData.distances(is_water, 0)
	var to_water := MapData.distances(is_water, 1)
	var result := Image.create(MAP_SIZE, MAP_SIZE, false, Image.FORMAT_RF)
	for i: int in range(is_water.size()):
		var distance := to_land[i] - 0.5 if is_water[i] == 1 else 0.5 - to_water[i]
		result.set_pixel(i % MAP_SIZE, i / MAP_SIZE, Color(distance, 0.0, 0.0))
	return result


func _paint_cell(cell: Vector2i) -> void:
	var type := _map.type_at(cell)
	var thing := _map.scenery_at(cell)
	var slide := 0.0 if thing != null and thing.covers_ground() else type.slide
	_terrain_tint.set_pixelv(cell, _map.color_at(cell) * _setup.world_type.ground_tint)
	_terrain_traits.set_pixelv(cell, Color(
		slide, 1.0 if type.material.is_liquid else 0.0, type.puddles, type.stones
	))


func _build_weather() -> void:
	_weather = Weather.new()
	_weather.name = "Weather"
	_weather.recipe = _setup.world_type.weather
	_weather.map = _map
	_weather.camera_rig = _camera_rig
	_weather.sun = _sun
	_weather.saved = _saved.get("weather", {})
	add_child(_weather)


func _start_economy() -> void:
	Economy.begin(_map)
	Economy.add(_setup.cargo)
	Progress.bring_assets(_setup.assets)
	if _is_loading():
		Progress.restore(_saved["progress"])
	Progress.bring(_setup.kept)


func _build_scenery() -> void:
	var field := SceneryField.new()
	field.name = "Scenery"
	field.map = _map
	field.weather = _weather
	field.ground_tint = _setup.world_type.ground_tint
	add_child(field)


func _build_settlements() -> void:
	var field := SettlementField.new()
	field.name = "Settlements"
	field.settlements = _map.settlements
	field.native_buildings = _horde_manager.native_buildings
	field.civilization = _map.civilization
	field.camera_rig = _camera_rig
	add_child(field)


## In debug mode the player turns the fog on.
func _has_fog() -> bool:
	return _setup.mission.mode.has_fog and not GameRun.is_debug


## What the player sees, and the dark over the rest.
func _build_vision(known_before: Array[Rect2i]) -> void:
	_vision = Vision.new()
	_vision.name = "Vision"
	_vision.map = _map
	_vision.unit_manager = _unit_manager
	_vision.enabled = _saved["vision"]["enabled"] if _is_loading() else _has_fog()
	_vision.known_before = known_before
	_vision.saved = _saved.get("vision", {})
	add_child(_vision)
	_horde_manager.vision = _vision
	var look := _make_fog(_vision.texture, _vision.explored_cells())
	look.vision = _vision
	add_child(look)


func _make_fog(texture: Texture2D, explored: PackedByteArray) -> FogLook:
	var look := FogLook.new()
	look.name = "FogLook"
	look.texture = texture
	look.explored = explored
	look.weather = _weather
	return look


func _build_finds() -> void:
	_finds = Finds.new()
	_finds.name = "Finds"
	_finds.process_mode = Node.PROCESS_MODE_PAUSABLE
	_finds.map = _map
	_finds.unit_manager = _unit_manager
	_finds.vision = _vision
	add_child(_finds)
	_finds.taken.connect(func(cell: Vector2i, thing: SceneryData) -> void:
		var yields := FindAbility.of(thing).yields
		_tell("%s: %s." % [thing.display_name, Economy.describe(yields)]))
	_finds.discovered.connect(func(_cell: Vector2i, thing: SceneryData) -> void:
		_tell("Found: %s. Send a unit to take it." % thing.display_name.to_lower()))


func _build_territories() -> void:
	var territories := Territories.new()
	territories.name = "Territories"
	territories.process_mode = Node.PROCESS_MODE_PAUSABLE
	territories.horde_manager = _horde_manager
	territories.unit_manager = _unit_manager
	territories.map = _map
	territories.danger = _setup.danger
	territories.route_preview = _route_preview
	territories.are_settled = _is_loading()
	add_child(territories)


## Nobody has seen anything of the map before the landing, whatever the mode.
func _cover_map() -> FogLook:
	var nothing := Vision.picture_of([], Vision.IN_SIGHT)
	var fog := _make_fog(ImageTexture.create_from_image(nothing), nothing.get_data())
	fog.name = "LandingFog"
	add_child(fog)
	return fog


## Let the player pick which part of the map to land in.
func _build_circle_screen() -> CircleScreen:
	var screen := CircleScreen.new()
	screen.name = "Circle"
	screen.map = _map
	screen.data = _type_of("town_hall")
	screen.camera_rig = _camera_rig
	if _setup.tutorial() != null:
		screen.note = _setup.tutorial().circle
		screen.speaker = _setup.tutorial().speaker
	screen.leave_requested.connect(_leave)
	add_child(screen)
	return screen


## Let the player pick where in the circle the Town Hall lands.
func _build_landing(circle: Vector2i) -> LandingScreen:
	var screen := LandingScreen.new()
	screen.name = "Landing"
	screen.zone = LandingZone.new(_map, _type_of("town_hall"), circle)
	screen.camera_rig = _camera_rig
	screen.ground_material = _ground_material
	if _setup.tutorial() != null:
		screen.note = _setup.tutorial().landing
		screen.speaker = _setup.tutorial().speaker
	screen.leave_requested.connect(_leave)
	add_child(screen)
	return screen


func _build_lighting() -> void:
	_sun = DirectionalLight3D.new()
	_sun.name = "Sun"
	_sun.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	_sun.light_energy = 1.2
	_sun.shadow_enabled = true
	# Everything that throws a shadow is drawn again for each split.
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sun.directional_shadow_split_1 = 0.25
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
	for id: String in BUILDINGS:
		var data := load("res://resources/building_data/%s.tres" % id) as BuildingData
		if data == null:
			push_error("main.gd: failed to load building data of " + id)
			continue
		_building_types.append(data)
		# Two ways of upgrading may lead to the same level.
		for level: BuildingData in data.later_levels():
			if level not in _building_types:
				_building_types.append(level)
	Progress.building_types = _building_types


func _build_hud() -> void:
	_hud = HUD.new()
	_hud.name = "HUD"
	add_child(_hud)
	_hud.setup_buttons(_placeable_types())


## The buildings the player can place, in build menu order.
func _placeable_types() -> Array[BuildingData]:
	var next_levels: Array[BuildingData] = []
	for data: BuildingData in _building_types:
		next_levels.append_array(data.upgrades)
	return _building_types.filter(func(data: BuildingData) -> bool:
		return not data.unique and data not in next_levels)


func _build_placer() -> void:
	_build_area = BuildArea.new()
	_build_area.name = "BuildArea"
	add_child(_build_area)

	_placer = BuildingPlacer.new()
	_placer.name = "BuildingPlacer"
	_placer.camera = _camera_rig.get_camera()
	_placer.buildings_parent = _buildings_parent
	_placer.build_area = _build_area
	add_child(_placer)


## A type of building by its id.
func _type_of(id: String) -> BuildingData:
	for data: BuildingData in _building_types:
		if data.id == id:
			return data
	push_error("main.gd: there is no building called " + id)
	return null


## The Town Hall costs nothing and stands from the start, where it landed.
func _place_town_hall_at_start(facing: int) -> void:
	var data := _type_of("town_hall")
	var size := data.turned(facing)
	var cell := _map.home - size / 2
	var node := _placer.build_node(data, cell, facing)
	_buildings_parent.add_child(node)
	BuildGrid.place_building(cell, size, node, data)
	BuildingLook.of(node).dig_in()


func _spawn_starting_units() -> void:
	var town_hall := BuildGrid.get_unique("town_hall")
	if town_hall == null:
		return
	# The flag stands in front, where there may be a cliff or a forest.
	_training.set_rally(town_hall, _nearest_open(_training.rally_of(town_hall)))
	var rally := _training.rally_of(town_hall)
	var units := _map.recipe.starting_units.duplicate()
	for asset: FactionAsset in _setup.assets:
		units.append_array(asset.units)
	for data: UnitData in units:
		var unit := _unit_manager.spawn(data, rally, town_hall, rally)
		unit.put_at(_nearest_open(unit.post))
	_training.count_population()


## A spot, or if nobody can stand there, the middle of the nearest cell that is open and has a
## way to the Town Hall.
func _nearest_open(at: Vector3) -> Vector3:
	var from := BuildGrid.world_to_cell(at)
	var best := at
	var least := INF
	for x: int in range(from.x - 12, from.x + 13):
		for y: int in range(from.y - 12, from.y + 13):
			var cell := Vector2i(x, y)
			if not BuildGrid.is_free(cell) or _map.reachable[y * MAP_SIZE + x] == 0:
				continue
			if cell == from:
				return at
			var middle := BuildGrid.cell_to_world_center(cell, Vector2i.ONE)
			if middle.distance_squared_to(at) < least:
				least = middle.distance_squared_to(at)
				best = middle
	return best


func _build_horde_manager() -> void:
	_horde_manager = HordeManager.new()
	_horde_manager.name = "HordeManager"
	_horde_manager.process_mode = Node.PROCESS_MODE_PAUSABLE
	_horde_manager.wave_plan = WavePlan.create(
		_setup.world_type.waves, _map.civilization, _map.run_seed, _setup.danger,
		_setup.mission
	)
	_horde_manager.can_call_waves = _setup.mission.mode.can_call_waves
	_horde_manager.guards = _setup.guards
	_horde_manager.map = _map
	_horde_manager.build_area = _build_area
	_horde_manager.camera_rig = _camera_rig
	_shots = Shots.new()
	_shots.name = "Shots"
	_shots.process_mode = Node.PROCESS_MODE_PAUSABLE
	_shots.horde_manager = _horde_manager
	add_child(_shots)
	_horde_manager.shots = _shots
	_crowd_shade = CrowdShade.new()
	add_child(_crowd_shade)
	_horde_manager.crowd_shade = _crowd_shade
	_fluids = Fluids.new()
	_fluids.map = _map
	_fluids.camera_rig = _camera_rig
	_fluids.horde_manager = _horde_manager
	_horde_manager.fluids = _fluids
	CrowdShade.show_in(_ground_material)
	add_child(_horde_manager)
	if _setup.mission.mode.waits_for_contact and not GameRun.is_debug:
		_horde_manager.get_wave_spawner().wait_for_contact(
			_setup.mission.mode.warning_time, _setup.mission.mode.delay_if_beaten)
	# Before anything shows the native buildings.
	if _is_loading():
		_horde_manager.bring_back(_saved["natives"], _links)

	_popups = LootPopups.new()
	_popups.name = "LootPopups"
	_popups.process_mode = Node.PROCESS_MODE_ALWAYS   # to stay in place when the camera moves
	add_child(_popups)
	# None of it shows where the player sees nothing.
	_horde_manager.unit_looted.connect(func(at: Vector3, loot: Dictionary) -> void:
		if _vision.sees(at):
			_popups.show_loot(at, loot))
	_horde_manager.burst.connect(func(at: Vector3, radius: float, color: Color) -> void:
		if _vision.sees(at):
			BurstRing.fire(self, at, radius, color))
	_horde_manager.exploded.connect(func(at: Vector3, push: Push, color: Color) -> void:
		if not _vision.sees(at):
			return
		Explosion.fire(self, at, push.radius, color)
		_feel_blast(at, push.radius))
	_horde_manager.struck_hard.connect(func(at: Vector3, look: ImpactLook) -> void:
		if look.is_like_blast:
			_feel_blast(at, look.shake)
		else:
			_camera_rig.shake(at, look.shake))


## What an explosion of that size, or a blow like one, does to the camera, its reception and pools.
func _feel_blast(at: Vector3, radius: float) -> void:
	_fluids.burst(at, radius)
	_camera_rig.shake(at, radius)
	Settings.feed.blast(Terrain.lift(at), radius, _camera_rig.get_camera())


func _build_tower_system() -> void:
	_tower_system = TowerSystem.new()
	_tower_system.name = "TowerSystem"
	_tower_system.process_mode = Node.PROCESS_MODE_PAUSABLE
	_tower_system.horde_manager = _horde_manager
	_tower_system.shots = _shots
	add_child(_tower_system)

	var looks := BuildingLooks.new()
	looks.name = "BuildingLooks"
	looks.tower_system = _tower_system
	looks.building_types = _building_types
	add_child(looks)
	_looks = looks


## The player's units, the buildings that train them and the ones that walk, and
## what constructs and upgrades buildings and clears forest.
func _build_units() -> void:
	_unit_manager = UnitManager.new()
	_unit_manager.name = "UnitManager"
	_unit_manager.process_mode = Node.PROCESS_MODE_PAUSABLE
	_unit_manager.horde_manager = _horde_manager
	_unit_manager.shots = _shots
	_unit_manager.crowd_shade = _crowd_shade
	var wading := Wading.new(_ground_material.get_shader_parameter("shore"))
	wading.name = "Wading"
	wading.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(wading)
	_unit_manager.wading = wading
	add_child(_unit_manager)
	_fluids.unit_manager = _unit_manager
	add_child(_fluids)
	Fluids.show_in(_ground_material)
	_unit_manager.deaths.came_down.connect(_fluids.burst)
	_horde_manager.deaths.came_down.connect(_fluids.burst)
	_unit_manager.deaths.came_down.connect(_camera_rig.shake)
	_horde_manager.deaths.came_down.connect(_camera_rig.shake)
	_horde_manager.unit_manager = _unit_manager

	_elevators = Elevators.new()
	_elevators.name = "Elevators"
	_elevators.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_elevators)
	_unit_manager.elevators = _elevators
	_unit_manager.way_missing.connect(func(unit: PlayerUnit) -> void:
		_hud.show_message("The %s can't get all the way there. %s" % [
			unit.data.display_name, unit.travel.limits if unit.travel != null else ""]))
	_unit_manager.sweep_begun.connect(
		func(unit: PlayerUnit, attack: AttackAbility, way: Vector3) -> void:
			if attack.look == null:   # a blast shows itself
				SweepMark.show_on(self, unit.position, way, attack))

	_training = Training.new()
	_training.name = "Training"
	_training.process_mode = Node.PROCESS_MODE_PAUSABLE
	_training.unit_manager = _unit_manager
	add_child(_training)

	_walking_buildings = WalkingBuildings.new()
	_walking_buildings.name = "WalkingBuildings"
	_walking_buildings.process_mode = Node.PROCESS_MODE_PAUSABLE
	_walking_buildings.horde_manager = _horde_manager
	_walking_buildings.tower_system = _tower_system
	add_child(_walking_buildings)

	_repairs = Repairs.new()
	_repairs.name = "Repairs"
	_repairs.process_mode = Node.PROCESS_MODE_PAUSABLE
	_repairs.placer = _placer
	add_child(_repairs)

	_construction = Construction.new()
	_construction.name = "Construction"
	_construction.process_mode = Node.PROCESS_MODE_PAUSABLE
	_construction.unit_manager = _unit_manager
	_construction.placer = _placer
	_construction.repairs = _repairs
	add_child(_construction)

	_forestry = Forestry.new()
	_forestry.name = "Forestry"
	_forestry.process_mode = Node.PROCESS_MODE_PAUSABLE
	_forestry.unit_manager = _unit_manager
	_forestry.training = _training
	add_child(_forestry)

	_gathering = Gathering.new()
	_gathering.name = "Gathering"
	_gathering.process_mode = Node.PROCESS_MODE_PAUSABLE
	_gathering.unit_manager = _unit_manager
	_gathering.training = _training
	_gathering.forestry = _forestry
	add_child(_gathering)
	_placer.gathering = _gathering

	_upgrades = Upgrades.new()
	_upgrades.name = "Upgrades"
	_upgrades.process_mode = Node.PROCESS_MODE_PAUSABLE
	_upgrades.placer = _placer
	add_child(_upgrades)
	_placer.upgrades = _upgrades
	_upgrades.orders_changed.connect(_placer.count_intelligence)

	_lowering = Lowering.new()
	_lowering.name = "Lowering"
	_lowering.process_mode = Node.PROCESS_MODE_PAUSABLE
	_lowering.horde_manager = _horde_manager
	_lowering.unit_manager = _unit_manager
	_lowering.upgrades = _upgrades
	add_child(_lowering)
	_placer.lowering = _lowering

	_powers = BuildingPowers.new()
	_powers.name = "BuildingPowers"
	_powers.process_mode = Node.PROCESS_MODE_PAUSABLE
	_powers.horde_manager = _horde_manager
	_powers.unit_manager = _unit_manager
	add_child(_powers)
	_powers.stomped.connect(func(building: Node3D, stomp: StompAbility) -> void:
		BuildingLook.of(building).stomp()
		BurstRing.fire(self, building.position, stomp.radius, stomp.color)
		_fluids.burst(building.position, stomp.radius))

	_improvements = Improvements.new()
	_improvements.name = "Improvements"
	_improvements.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_improvements)
	_placer.improvements = _improvements

	_history = BuildHistory.new()
	_history.name = "BuildHistory"
	_history.process_mode = Node.PROCESS_MODE_PAUSABLE
	_history.placer = _placer
	_history.construction = _construction
	_history.training = _training
	_history.unit_manager = _unit_manager
	_history.forestry = _forestry
	add_child(_history)


## What the player unlocks, decrees, ships and aims for.
func _build_progress() -> void:
	_research = Research.new()
	_research.name = "Research"
	_research.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_research)

	_government = Government.new()
	_government.name = "Government"
	_government.process_mode = Node.PROCESS_MODE_PAUSABLE
	_government.unit_manager = _unit_manager
	_government.training = _training
	_government.deepened.connect(func(policy: DecreeData) -> void:
		_tell("%s has deepened: %s." % [
			policy.display_name, policy.effect_text(_government.step_of(policy))]))
	add_child(_government)

	_orbit = Orbit.new()
	_orbit.name = "Orbit"
	_orbit.process_mode = Node.PROCESS_MODE_PAUSABLE
	_orbit.stockpile = _setup.stockpile.duplicate()
	add_child(_orbit)
	_history.orbit = _orbit
	_looks.follow(_training, _gathering, _research, _orbit, _upgrades)

	_mission = Mission.new()
	_mission.name = "Mission"
	_mission.process_mode = Node.PROCESS_MODE_PAUSABLE
	_mission.data = _setup.mission
	_mission.horde_manager = _horde_manager
	_mission.orbit = _orbit
	_mission.shipping = _setup.shipping
	add_child(_mission)


func _build_fire() -> void:
	_fire = Fire.new()
	_fire.name = "Fire"
	_fire.recipe = load("res://resources/fire_data/standard.tres") as FireRecipe
	_fire.map = _map
	_fire.weather = _weather
	_fire.horde_manager = _horde_manager
	_fire.unit_manager = _unit_manager
	_fire.repairs = _repairs
	add_child(_fire)


## The quartermaster explains the game. It only watches what the player does.
func _build_tutorial() -> void:
	_tutorial = Tutorial.new()
	_tutorial.name = "Tutorial"
	_tutorial.data = _setup.tutorial()
	_tutorial.map = _map
	_tutorial.camera_rig = _camera_rig
	_tutorial.unit_manager = _unit_manager
	_tutorial.horde_manager = _horde_manager
	_tutorial.training = _training
	_tutorial.research = _research
	_tutorial.improvements = _improvements
	_tutorial.comms = _hud.comms
	_tutorial.saved = _saved.get("tutorial", {})
	_tutorial.changed.connect(func() -> void: _hud.task = _tutorial.task())
	_hud.end_lesson_requested.connect(_tutorial.end)
	add_child(_tutorial)


func _build_game_over_screen() -> void:
	_game_over_screen = GameOverScreen.new()
	_game_over_screen.name = "GameOverScreen"
	add_child(_game_over_screen)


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

	var bars := HealthBars.new()
	bars.name = "HealthBars"
	bars.camera = _camera_rig.get_camera()
	bars.placer = _placer
	bars.unit_manager = _unit_manager
	bars.horde_manager = _horde_manager
	add_child(bars)

	# After the selection, so that it hears of clicks first.
	_unit_orders = UnitOrders.new()
	_unit_orders.name = "UnitOrders"
	_unit_orders.camera = _camera_rig.get_camera()
	_unit_orders.placer = _placer
	_unit_orders.selection = _selection
	_unit_orders.unit_manager = _unit_manager
	_unit_orders.construction = _construction
	_unit_orders.forestry = _forestry
	_unit_orders.gathering = _gathering
	_unit_orders.walking_buildings = _walking_buildings
	add_child(_unit_orders)


## What the player sees while working out what to build.
func _build_previews() -> void:
	var joints := CornerJoints.new()
	joints.name = "CornerJoints"
	joints.looks = _looks
	joints.wall = _building_types.filter(func(data: BuildingData) -> bool: return data.is_drawn)[0]
	add_child(joints)

	var placement := PlacementPreview.new()
	placement.name = "PlacementPreview"
	placement.camera = _camera_rig.get_camera()
	placement.placer = _placer
	add_child(placement)

	var gathering_look := GatheringLook.new()
	gathering_look.name = "GatheringLook"
	gathering_look.gathering = _gathering
	gathering_look.selection = _selection
	gathering_look.placer = _placer
	add_child(gathering_look)

	var amounts := DepositLabels.new()
	amounts.name = "DepositLabels"
	amounts.camera = _camera_rig.get_camera()
	amounts.gathering = _gathering
	amounts.selection = _selection
	amounts.placer = _placer
	amounts.vision = _vision
	amounts.finds = _finds
	add_child(amounts)

	var area_preview := BuildAreaPreview.new()
	area_preview.name = "BuildAreaPreview"
	area_preview.build_area = _build_area
	area_preview.placer = _placer
	area_preview.ground_material = _ground_material
	add_child(area_preview)

	_route_preview = RoutePreview.new()
	_route_preview.name = "RoutePreview"
	_route_preview.camera = _camera_rig.get_camera()
	_route_preview.placer = _placer
	_route_preview.horde_manager = _horde_manager
	_route_preview.walking_buildings = _walking_buildings
	_route_preview.construction = _construction
	_route_preview.unit_manager = _unit_manager
	_route_preview.lowering = _lowering
	_route_preview.vision = _vision
	add_child(_route_preview)

	var stand_markers := StandMarkers.new()
	stand_markers.name = "StandMarkers"
	stand_markers.unit_manager = _unit_manager
	stand_markers.route_preview = _route_preview
	add_child(stand_markers)


func _build_debug_mode() -> void:
	_debug_mode = DebugMode.new()
	_debug_mode.name = "DebugMode"
	_debug_mode.camera = _camera_rig.get_camera()
	_debug_mode.placer = _placer
	_debug_mode.hud = _hud
	_debug_mode.horde_manager = _horde_manager
	_debug_mode.route_preview = _route_preview
	_debug_mode.vision = _vision
	_debug_mode.makers = [
		_construction, _upgrades, _improvements, _training, _research, _unit_manager,
	]
	_debug_mode.is_loaded = _is_loading()
	add_child(_debug_mode)


## After everything stands, and after a loaded run is back.
func _build_recorder() -> void:
	_recorder = FightRecorder.new()
	_recorder.name = "FightRecorder"
	_recorder.process_mode = Node.PROCESS_MODE_PAUSABLE
	_recorder.setup = _setup
	_recorder.map = _map
	_recorder.horde_manager = _horde_manager
	_recorder.unit_manager = _unit_manager
	_recorder.training = _training
	_recorder.research = _research
	_recorder.government = _government
	_recorder.improvements = _improvements
	_recorder.vision = _vision
	_recorder.played = _played
	add_child(_recorder)
	_horde_manager.recorder = _recorder


func _build_sound() -> void:
	MenuMusic.end()
	_sound = BattleSound.new()
	_sound.name = "BattleSound"
	_sound.process_mode = Node.PROCESS_MODE_ALWAYS   # it goes on, muffled, while time stands still
	_sound.recipe = load("res://resources/sound_data/standard.tres") as SoundRecipe
	_sound.horde_manager = _horde_manager
	_sound.unit_manager = _unit_manager
	_sound.lowering = _lowering
	_sound.camera_rig = _camera_rig
	_sound.vision = _vision
	_sound.selection = _selection
	_sound.fire = _fire
	_sound.fluids = _fluids
	add_child(_sound)
	_horde_manager.sounds = _sound
	_shots.sounds = _sound


func _wire_signals() -> void:
	# Not before the run has started, or everything that a saved one had would float up.
	Economy.gained.connect(_popups.show_gain)
	_hud.build_requested.connect(_on_build_requested)
	_hud.action_requested.connect(_on_action_requested)
	_hud.order_requested.connect(_on_order_requested)
	_hud.selection_picked.connect(_selection.pick)
	_unit_orders.refused.connect(
		func(reason: String) -> void: _hud.show_message(reason, UiArt.RED))
	_unit_orders.aiming_stopped.connect(_hud.clear_message)
	_upgrades.upgraded.connect(_on_upgraded)
	_improvements.improved.connect(_on_improved)
	_forestry.clearing_started.connect(_on_clearing_started)
	_forestry.clearing_finished.connect(_on_clearing_finished)
	_hud.cancel_training_requested.connect(_on_cancel_training_requested)
	_hud.wall_tool_requested.connect(_on_wall_tool_requested)
	_hud.from_edge_requested.connect(_on_from_edge_requested)
	_hud.demolish_requested.connect(_on_demolish_requested)
	_hud.cancel_requested.connect(_on_cancel_requested)
	_hud.back_requested.connect(_on_back_requested)
	_hud.pause_requested.connect(_toggle_pause)
	_hud.location_picked.connect(_camera_rig.go_to)
	_hud.restart_requested.connect(func(run_seed: int) -> void:
		_save_before_leaving()
		GameRun.restart(get_tree(), run_seed))
	_hud.saves_requested.connect(_open_saved_games)
	_hud.menu_requested.connect(_leave)
	_hud.exit_requested.connect(_exit_to_desktop)
	_repairs.ran_out.connect(func(building: Node3D, missing: PackedStringArray) -> void:
		_hud.show_message("Not enough %s to repair the %s." % [
			" or ".join(missing), (building.get_meta("building_data") as BuildingData).display_name
		], UiArt.RED))
	Progress.unit_upgraded.connect(func(_id: String) -> void: Handbook.forget())
	_research.learned.connect(func(tech: TechData) -> void:
		_hud.comms.add(QUARTERMASTER, tech.announcement()))
	_orbit.delivered.connect(func(_building: Node3D, shipment: ShipmentData) -> void:
		if shipment.repeats:
			return   # or it would be told all the time
		_tell("%d %s reached %s." % [
			shipment.amount, Economy.display_name(shipment.resource).to_lower(),
			"orbit" if shipment.is_up else "the settlement"
		]))
	_fire.broke_out.connect(func(at: Vector3) -> void:
		_hud.ping(at)
		_tell("Fire!", UiArt.RED)
		_hud.suggest("Fire", "Fire!", UiArt.RED))
	_gathering.used_up.connect(func(node: Node3D) -> void:
		var data: BuildingData = node.get_meta("building_data")
		_hud.ping(node.position)
		_tell("There is no %s left near the %s." % [
			Economy.display_name(ExtractAbility.of(data).resource).to_lower(), data.display_name
		], UiArt.RED))
	_mission.completed.connect(_on_mission_completed)
	_camera_rig.right_clicked.connect(_on_right_clicked)
	_unit_orders.building_spot_picked.connect(_send_buildings)
	_hud.spot_ordered.connect(_on_spot_ordered)
	_hud.idle_worker_requested.connect(_select_idle_worker)
	_hud.government_requested.connect(_open_government)
	_hud.next_wave_requested.connect(_on_next_wave_requested)
	_placer.placement_done.connect(_on_placement_done)
	_selection.changed.connect(_on_selection_changed)
	_placer.building_placed.connect(_on_building_placed)
	_placer.building_removed.connect(_on_building_removed)
	_placer.removal_finished.connect(_on_removal_finished)
	_placer.placement_cancelled.connect(_hud.clear_message)
	_placer.placement_refused.connect(_on_placement_refused)
	_horde_manager.wave_started.connect(_on_wave_started)
	_horde_manager.native_buildings.settlement_destroyed.connect(_on_settlement_destroyed)
	_horde_manager.get_wave_spawner().others_warned.connect(_on_others_warned)
	_horde_manager.get_wave_spawner().first_wave_delayed.connect(_on_first_wave_delayed)
	_vision.settlement_found.connect(_on_settlement_found)
	_horde_manager.core_destroyed.connect(_on_core_destroyed)
	_horde_manager.unit_killed.connect(func() -> void: _stats.kills += 1)
	_training.unit_trained.connect(func(_unit: PlayerUnit) -> void: _stats.trained += 1)
	_unit_manager.unit_lost.connect(func(_unit: PlayerUnit) -> void: _stats.lost += 1)


# ---------------------------------------------------------------------------
# Signal handlers
# ---------------------------------------------------------------------------

## The first one that the player finds wakes the natives up.
func _on_settlement_found(settlement: Settlement) -> void:
	var spawner := _horde_manager.get_wave_spawner()
	_stats.found[_map.settlements.find(settlement)] = _played
	_hud.ping(settlement.middle())
	if spawner.waits_for_contact:
		spawner.make_contact(settlement)
		var warning := spawner.time_to_warning()
		_tell("The locals have seen you, and will come." if warning < 0.0 else (
			"The locals have seen you. They warn the others in %s." % HUD.clock(warning)), UiArt.RED)
	elif not spawner.do_all_know:
		spawner.make_contact(settlement)
		_tell("Another settlement has seen you. It will attack too.", UiArt.RED)
	else:
		_tell("You have found another settlement of the locals.", UiArt.RED)


func _on_settlement_destroyed(settlement: Settlement) -> void:
	_stats.destroyed[_map.settlements.find(settlement)] = _played
	_tell("The settlement is destroyed.")


func _on_others_warned() -> void:
	_tell("Every settlement of the locals knows about you now.", UiArt.RED)


## Told last, because the settlement may be destroyed and the others warned at the same moment.
func _on_first_wave_delayed(seconds: float) -> void:
	(func() -> void:
		var news := "Their main halls have fallen."
		if _horde_manager.get_wave_spawner().do_all_know:
			news += " All other settlements know about you now."
		_tell(news + " The first wave comes %s later." % HUD.clock(seconds))).call_deferred()


## Back to where the run was started from.
func _leave() -> void:
	_save_before_leaving()
	if _setup.is_expedition:
		GameRun.open_sector(get_tree())
	else:
		GameRun.open_menu(get_tree())


## Quit the game. Asks first if the run couldn't be saved, or autosave is off.
func _exit_to_desktop(menu: GameMenu) -> void:
	_save_before_leaving()
	var lost := _lost_by_loading()
	if lost == "":
		get_tree().quit()
	else:
		menu.ask_to_exit(lost)


func _on_build_requested(data: BuildingData) -> void:
	_hud.open_category(data.category)
	_placer.start_placement(data)
	var hint := "Shift places more."
	if data.is_drawn:
		hint = _hud.wall_hint()
	elif data.is_repeated:
		hint = ""
	var extract := ExtractAbility.of(data)
	if extract != null:
		hint = "Place it near %s. %s" % [
			"rocks" if extract.resource == Economy.STONE else "trees", hint]
	if data.can_turn():
		hint += " Q and E turn it."
	var missing := Economy.missing(data.cost)
	if not missing.is_empty():
		hint = "Not enough %s for a %s yet." % [" or ".join(missing), data.display_name]
	_hud.show_message(hint.strip_edges(), UiArt.TEXT, true)


func _on_wall_tool_requested(tool: BuildingPlacer.Tool) -> void:
	_placer.set_tool(tool)
	_hud.show_message(_hud.wall_hint(), UiArt.TEXT, true)


func _on_from_edge_requested() -> void:
	_placer.set_from_edge(not _placer.from_edge)
	_hud.show_message(_hud.wall_hint(), UiArt.TEXT, true)


func _on_selection_changed() -> void:
	# Its actions take the place of the build menu's page. Losing one of several units,
	# or adding some, leaves an open page alone.
	var has_units := _selection.own_unit != null
	if _hud.is_building_selected() or (has_units and not _had_units):
		_hud.close_build_menu()
	_had_units = has_units


## One of the buttons of the selected buildings; see BuildingActions.
func _on_action_requested(action: EntityData) -> void:
	if action is UnitData:
		_train(action)
	elif action is BuildingData:
		_upgrade(action)
	elif action is ImprovementData:
		_improve(action)
	elif action is CommandData:
		match (action as CommandData).kind:
			CommandData.Kind.REPAIR:
				_repair()
			CommandData.Kind.AIM:
				_aim()
			CommandData.Kind.LOWER:
				_lower(_selection.buildings)
			CommandData.Kind.RAISE:
				_raise(_selection.buildings)
			CommandData.Kind.LOWER_JOINED:
				_lower(_lowering.lowerable_joined(_selection.buildings))
			CommandData.Kind.RAISE_JOINED:
				_raise(_lowering.raisable_joined(_selection.buildings))
			CommandData.Kind.CLEAR_ELEMENT:
				_clear_element()
			CommandData.Kind.GOVERN:
				_open_government()
			CommandData.Kind.RALLY:
				_unit_orders.wait_for_buildings()
				_hud.show_message("Click where they should gather. Right-click to stop.", UiArt.TEXT, true)
			CommandData.Kind.WALK when not _selection.own_units.is_empty():
				_on_order_requested(UnitOrders.Command.MOVE)
			CommandData.Kind.WALK:
				_unit_orders.wait_for_buildings()
				_hud.show_message("Click where to walk to. Right-click to stop.", UiArt.TEXT, true)
	else:
		var refusal := ""
		if action is TechData:
			refusal = _order_research(action)
		elif action is ShipmentData:
			refusal = _order_shipment(action)
		if refusal != "":
			_hud.show_message(refusal, UiArt.RED)


func _open_government() -> void:
	var town_hall := BuildGrid.get_unique("town_hall")
	if town_hall == null:
		return
	var window := GovernmentWindow.new()
	window.government = _government
	window.town_hall = town_hall
	window.decree_requested.connect(func(decree: DecreeData) -> void:
		var refusal := _government.order(town_hall, decree)
		window.refresh(refusal, UiArt.RED))
	add_child(window)


## The first building that is free takes it. If one is at it already, stop that.
func _order_research(tech: TechData) -> String:
	for building: Node3D in _selection.leading_buildings():
		if _research.tech_of(building) == tech:
			var refund := _research.cancel(building)
			_tell("Research stopped. Returned %s." % Economy.describe(refund))
			return ""
	for building: Node3D in _selection.leading_buildings():
		if not _research.is_busy(building):
			return _research.order(building, tech)
	return _research.order(_selection.building, tech)


func _order_shipment(shipment: ShipmentData) -> String:
	if shipment.repeats:
		_orbit.toggle_repeat(
			_selection.leading_buildings(), shipment.resource, shipment.is_up)
		return ""
	for building: Node3D in _selection.leading_buildings():
		if not _orbit.is_busy(building):
			return _orbit.order(building, shipment)
	return _orbit.order(_selection.building, shipment)


## Repair what is damaged of the selection. If all of that is being repaired, stop.
func _repair() -> void:
	var damaged := _selection.buildings.filter(_repairs.is_damaged)
	if damaged.is_empty():
		_hud.show_message("Nothing is damaged here.")
	elif damaged.all(_repairs.is_repairing):
		for building: Node3D in damaged:
			_repairs.stop(building)
		_hud.show_message("Repairs stopped.")
	else:
		for building: Node3D in damaged:
			_repairs.start(building)
		if not _construction.has_willing_worker():
			_hud.show_message("Repairs take a worker. Train one at the Town Hall."
				if _construction.worker_count() == 0
				else "Repairs take a worker, and all of yours were told to stay where they are.")


func _lower(buildings: Array[Node3D]) -> void:
	var problem := Progress.problem(BuildingActions.LOWER)
	if problem == "" and _lowering.lower(buildings) == 0:
		problem = "Nothing here can be lowered now."
	if problem != "":
		_hud.show_message(problem, UiArt.RED)


func _raise(buildings: Array[Node3D]) -> void:
	var problem := Progress.problem(BuildingActions.RAISE)
	if problem == "" and _lowering.raise(buildings) == 0:
		problem = "Nothing here is lowered."
		if not _lowering.raisable(buildings).is_empty():
			problem = "The pumps need %d more seconds." % ceili(_lowering.rest_left())
	if problem != "":
		_hud.show_message(problem, UiArt.RED)


## Have the selected towers go for the next kind of target, whatever their upgrades.
func _aim() -> void:
	var next := (_tower_system.aim_of(_selection.building) + 1) % TowerSystem.AIM_NAMES.size()
	var data: BuildingData = _selection.building.get_meta("building_data")
	for building: Node3D in _selection.buildings:
		if building.get_meta("building_data") != data or BuildGrid.is_site(building):
			continue
		_tower_system.set_aim(building, next as TowerSystem.Aim)
	_hud.show_message("Target: %s." % TowerSystem.AIM_NAMES[next])


func _train(data: UnitData) -> void:
	# Of several buildings, the one with the shortest queue takes it.
	var trainer := _selection.building
	for other: Node3D in _selection.leading_buildings():
		if _training.queue_of(other).size() < _training.queue_of(trainer).size():
			trainer = other
	var refusal := _training.order(trainer, data)
	if refusal != "":
		_hud.show_message(refusal, UiArt.RED)


## Attack, Move and Patrol wait for a click on the map. The others are done at once.
func _on_order_requested(command: UnitOrders.Command) -> void:
	if _debug_mode != null:
		_debug_mode.stop_placing()
	if _unit_orders.give(command) and _unit_orders.is_aiming():
		var hint := "Click where to go."
		if command == UnitOrders.Command.ATTACK:
			hint = "Click a local, or a spot to fight your way to."
		elif command == UnitOrders.Command.PATROL:
			hint = "Click the other end of the patrol."
		elif command == UnitOrders.Command.DIG_IN:
			hint = "Click where to dig in."
		_hud.show_message(hint + " Right-click to stop.", UiArt.TEXT, true)


## Upgrade every selected building that isn't being upgraded yet to a level, as far as the
## resources go. If all of them are, stop that.
func _upgrade(next: BuildingData) -> void:
	var waiting := _selection.leading_buildings().filter(
		func(building: Node3D) -> bool: return not _upgrades.is_upgrading(building))
	if waiting.is_empty():
		var refund: Dictionary = {}
		for building: Node3D in _selection.leading_buildings():
			refund = Economy.sum(refund, _upgrades.cancel(building))
		_hud.show_message("Upgrade stopped. Returned %s." % Economy.describe(refund))
		return
	var started := 0
	for building: Node3D in waiting:
		var refusal := _upgrades.order(building, next)
		if refusal != "":
			if started > 0:
				refusal = "Upgrading %d of %d. %s" % [started, waiting.size(), refusal]
			_hud.show_message(refusal, UiArt.RED)
			return
		started += 1


## Take one thing about the selected buildings a step further, as far as the resources go. If
## all that can is being done, stop that.
func _improve(what: ImprovementData) -> void:
	var waiting := _improvements.next_in(_selection.leading_buildings(), what)
	if waiting.is_empty():
		var busy := _selection.leading_buildings().filter(_improvements.is_improving.bind(what))
		if busy.is_empty() and _selection.leading_buildings().any(_improvements.is_slot_busy.bind(what)):
			_hud.show_message("Something else of that kind is being put in. Wait for it, or stop it.")
			return
		if busy.is_empty():
			_hud.show_message("%s can't get any better." % what.display_name)
			return
		var refund: Dictionary = {}
		for building: Node3D in busy:
			refund = Economy.sum(refund, _improvements.cancel(building, what))
		_hud.show_message("Upgrade stopped. Returned %s." % Economy.describe(refund))
		return
	var room := _improvements.room_problem(waiting, what)
	if waiting.size() > 0 and what.steps[0].problem() == "" and room != "":
		_hud.show_message(room, UiArt.RED)
		return
	var started := 0
	for building: Node3D in waiting:
		var refusal := _improvements.order(building, what)
		if refusal != "":
			if started > 0:
				refusal = "Upgrading %d of %d. %s" % [started, waiting.size(), refusal]
			_hud.show_message(refusal, UiArt.RED)
			return
		started += 1


## Take the element out of the selected buildings. It has to be asked for twice, because nothing is
## given back.
func _clear_element() -> void:
	var having := _selection.leading_buildings().filter(func(building: Node3D) -> bool:
		return not _improvements.elements_of(building).is_empty())
	if having.is_empty():
		_hud.show_message("There is no element in it.")
		return
	if having != _clearing or Time.get_ticks_msec() > _clearing_until:
		_clearing = having
		_clearing_until = Time.get_ticks_msec() + CLEARING_TIME
		_hud.show_message("Click or press [N] again to take the element out of %s. Nothing is given back." % (
			"it" if having.size() == 1 else "%d towers" % having.size()), UiArt.RED)
		return
	_clearing = []
	for building: Node3D in having:
		_improvements.clear_element(building)
	_hud.show_message("The element is taken out.")


func _on_improved(building: Node3D, what: ImprovementData, level: int) -> void:
	_tell("%s: %s is ready." % [
		(building.get_meta("building_data") as BuildingData).display_name, what.level_name(level)
	])


func _on_upgraded(_building: Node3D, data: BuildingData) -> void:
	for tech: TechData in Progress.learn_kept():
		_hud.comms.add(QUARTERMASTER, tech.announcement())
	if not _placer.is_placing():
		_hud.show_message("%s is ready." % data.display_name)


func _on_clearing_started(_building: Node3D) -> void:
	_hud.show_message("Woodcutters trained from now on will clear this forest.")


func _on_clearing_finished(_building: Node3D) -> void:
	if not _placer.is_placing():
		_hud.show_message("The forest around the flag is cleared.")


func _on_cancel_training_requested(index: int) -> void:
	_training.cancel(_selection.building, index)


func _on_demolish_requested() -> void:
	_placer.remove(_selection.buildings)


## Take back the last building, line or circle of walls or removal, or do it again. A shape
## that is still being drawn, or a building that is held to turn it, is only given up.
func _on_undo_requested(redo: bool) -> void:
	if _placer.has_begun():
		_placer.cancel_step()
		return
	var result := _history.redo() if redo else _history.undo()
	_hud.show_message(result[1], UiArt.TEXT if result[0] else UiArt.RED)


## The Cancel button: call off what is going on, the last thing first. It never leaves a menu.
func _on_cancel_requested() -> void:
	if not _call_off():
		_cancel_work()


## The Back button: the previous menu, or let go of the selection. It never calls anything off.
func _on_back_requested() -> void:
	if _hud.is_menu_open():
		_hud.close_menu()
	elif _hud.can_let_go():
		_selection.clear()


## Esc drops what is in hand, then goes back one menu at a time, and then lets go of the selection.
## With nothing of that left, the menu of the game opens. It never calls off what was paid for; only
## the Cancel button does.
func _step_back() -> void:
	if _call_off():
		return
	if _hud.is_menu_open():
		_hud.close_menu()
	elif not _selection.all().is_empty():
		_selection.clear()
	elif not _is_over:
		_hud.open_menu()


## Call off what waits for the next click: the box being dragged, an order, the walls being drawn
## or placing. Returns false if there is nothing.
func _call_off() -> bool:
	if _selection.is_drawing_box():
		_selection.cancel_box()
	elif _unit_orders.is_aiming():
		_unit_orders.stop_aiming()
	elif _debug_mode != null and _debug_mode.is_placing():
		_debug_mode.stop_placing()
	elif _placer.is_placing():
		_placer.cancel_step()
	else:
		return false
	return true


## Call off the last thing that the leading buildings were told to make: a unit in training,
## an upgrade or research. All of it is paid back. Returns false if there is nothing. It never
## removes a building, not even an unfinished one, so that Cancel can't cost one by accident.
func _cancel_work() -> bool:
	var buildings := _selection.leading_buildings()
	if buildings.is_empty():
		return false
	var trainer: Node3D = buildings[0]
	for building: Node3D in buildings:
		if _training.queue_of(building).size() > _training.queue_of(trainer).size():
			trainer = building
	var queue := _training.queue_of(trainer)
	if not queue.is_empty():
		var unit: UnitData = queue.back()
		_training.cancel(trainer, queue.size() - 1)
		_hud.show_message("%s cancelled. Returned %s." % [unit.display_name, Economy.describe(unit.cost)])
		return true
	var refund: Dictionary = {}
	for building: Node3D in buildings:
		refund = Economy.sum(refund, _upgrades.cancel(building))
	if not refund.is_empty():
		_hud.show_message("Upgrade stopped. Returned %s." % Economy.describe(refund))
		return true
	# Several can go on at once, so only the one that was ordered last.
	for building: Node3D in buildings:
		var improving := _improvements.jobs_of(building)
		if improving.is_empty():
			continue
		var what: ImprovementData = improving.keys().back()
		for each: Node3D in buildings:
			refund = Economy.sum(refund, _improvements.cancel(each, what))
		_hud.show_message("%s upgrade stopped. Returned %s." % [
			what.display_name, Economy.describe(refund)
		])
		return true
	for building: Node3D in buildings:
		refund = Economy.sum(refund, _research.cancel(building))
	if not refund.is_empty():
		_tell("Research stopped. Returned %s." % Economy.describe(refund))
		return true
	return false


## A right click on the map. For selected units, see UnitOrders.
func _on_right_clicked(screen_pos: Vector2) -> void:
	if _debug_mode != null and _debug_mode.is_placing():
		_debug_mode.stop_placing()
	elif _unit_orders.is_aiming():
		_unit_orders.stop_aiming()
	elif _placer.is_placing():
		_placer.cancel_step()
	elif not _selection.own_units.is_empty():
		_unit_orders.right_click(screen_pos)
	elif _selection.building != null:
		var camera := _camera_rig.get_camera()
		screen_pos = TubeGlass.to_picture(screen_pos)
		var at: Variant = Terrain.pick(
			camera.project_ray_origin(screen_pos), camera.project_ray_normal(screen_pos)
		)
		if at == null:
			return
		_send_buildings(at)


## An order given on the minimap.
func _on_spot_ordered(at: Vector3, is_right: bool) -> void:
	if is_right and _unit_orders.is_aiming():
		_unit_orders.stop_aiming()
	elif _unit_orders.is_aiming() or not _selection.own_units.is_empty():
		_unit_orders.order_at(at)
	elif _selection.building != null:
		_send_buildings(at)


## Send off the selected buildings that can walk, or else move the flags of those that train
## units.
func _send_buildings(at: Vector3) -> void:
	var walkers := _selection.walkers()
	if not walkers.is_empty():
		var refusal := _walking_buildings.order_all(walkers, at)
		if refusal != "":
			_hud.show_message(refusal, UiArt.RED)
		return
	for building: Node3D in _selection.buildings:
		_training.set_rally(building, at)   # does nothing for the others


## The one building asked for is placed, so go back to where the build menu was opened.
func _on_placement_done() -> void:
	_hud.close_build_menu()
	if not _lacks_workers():
		_hud.clear_message()


func _on_building_placed(_node: Node3D, _data: BuildingData, _cell: Vector2i) -> void:
	if _lacks_workers():
		_hud.show_message("You have no workers. Train one at the Town Hall.", UiArt.RED, true)


## True if nothing gets built because there is nobody to do it.
func _lacks_workers() -> bool:
	var is_instant := _debug_mode != null and _debug_mode.is_instant
	return _construction.worker_count() == 0 and not is_instant


func _on_building_removed(node: Node3D, data: BuildingData, refund: Dictionary) -> void:
	var returned := Economy.sum(refund, _training.close(node))
	returned = Economy.sum(returned, _upgrades.cancel(node))
	returned = Economy.sum(returned, _improvements.cancel_all(node))
	returned = Economy.sum(returned, _research.cancel(node))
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


## Have the next wave come now. The final assault asks first, because it can end the run.
func _on_next_wave_requested() -> void:
	var spawner := _horde_manager.get_wave_spawner()
	var problem := spawner.call_problem()
	if problem != "":
		_hud.show_message(problem, UiArt.RED, true)
	elif spawner.is_assault():
		ConfirmWindow.ask(
			self, "Call the final assault?",
			"It comes from every settlement at once, %s before its time." % HUD.clock(
				spawner.time_to_next_wave()),
			"Call it", "Wait", spawner.call_next_wave)
	else:
		spawner.call_next_wave()


func _on_wave_started(index: int, size: int) -> void:
	_hud.flash("HOSTILES INCOMING")
	if not _placer.is_placing():
		_hud.show_message("%s %d locals approaching!" % [
			"The final assault!" if _horde_manager.get_wave_spawner().is_assault()
			else "Wave %d:" % (index + 1), size
		], UiArt.RED)


## Show a message, unless the player needs the one about placing.
func _tell(text: String, color: Color = UiArt.INK) -> void:
	if not _placer.is_placing():
		_hud.show_message(text, color)


## Keep the camera's subject in the middle of the part of the window that the
## interface leaves open.
func _update_view_shift() -> void:
	var height := get_viewport().get_visible_rect().size.y
	_camera_rig.view_shift = (HUD.covered_bottom() - HUD.covered_top()) / height


func _on_core_destroyed() -> void:
	_end_run(false)


func _on_mission_completed() -> void:
	if not GameRun.is_debug and not _horde_manager.is_core_dead():
		_end_run(true)


func _end_run(is_won: bool) -> void:
	if _is_over:
		return
	_is_over = true
	_recorder.finish(is_won)
	_freeze_for_game_over()
	if _setup.is_expedition and Campaign.current != null:
		Campaign.current.finish(is_won, _orbit.stockpile, Progress.known())
	_game_over_screen.show_result(is_won, _setup, _mission.current_wave(), _stats, _played)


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
	if get_tree().paused:
		return
	_played += delta
	# Between two steps of all systems, because children come after this node.
	if GameRun.is_played and Settings.is_on(&"autosave") and _played >= _autosave_at:
		_save_run("Autosave", SavedGames.Kind.AUTO)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_pause"):
		_toggle_pause()
	elif event.is_action_pressed("build_cancel"):
		_step_back()
	elif event.is_action_pressed("debug_nav"):
		_nav_debug_visible = not _nav_debug_visible
		_toggle_nav_debug(_nav_debug_visible)
	elif event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		if not _press_general_key(key) and not key.is_command_or_control_pressed() and not key.alt_pressed:
			_press_button_key(key)


## The keys that work whatever is selected. Returns false if it is none of them.
func _press_general_key(key: InputEventKey) -> bool:
	var is_control := key.is_command_or_control_pressed()
	# By its place on the keyboard, because some need Shift for the number.
	var number := (key.physical_keycode if key.physical_keycode != 0 else key.keycode) - KEY_0
	if number >= 0 and number <= 9:
		_press_number(number, is_control, key.shift_pressed)
		return true
	match key.keycode:
		KEY_F1:
			HandbookWindow.open(get_tree(), _hud.handbook_topic())
		KEY_F2:
			_open_government()
		KEY_F5:
			_open_saved_games()
		KEY_F6:
			var problem := _save_run("Quicksave", SavedGames.Kind.QUICK)
			_hud.show_message(
				"Game saved. F7 loads it." if problem == "" else problem,
				UiArt.INK if problem == "" else UiArt.RED)
		KEY_F7:
			_load_quicksave()
		KEY_F8, KEY_QUOTELEFT:
			_select_idle_worker()
		KEY_F9:
			_hud.toggle_tracker()
		KEY_F11:
			_on_next_wave_requested()
		KEY_BACKSPACE:
			var town_hall := BuildGrid.get_unique("town_hall")
			if town_hall != null:
				_look_at_selected(town_hall)
		KEY_TAB:
			_selection.lead_next(-1 if key.shift_pressed else 1)
		KEY_ENTER, KEY_KP_ENTER:
			var at: Variant = _hud.next_alert()
			if at != null:
				_camera_rig.go_to(at)
		KEY_Z, KEY_Y:
			if not is_control:
				return false
			# Ctrl+Z, and Ctrl+Y or Ctrl+Shift+Z.
			_on_undo_requested(key.keycode == KEY_Y or key.shift_pressed)
		_:
			return false
	return true


## Ctrl keeps the selection under a number, Shift adds it there, and the number alone selects
## that group. A second time shortly after, it also moves the camera there.
func _press_number(number: int, keep: bool, add: bool) -> void:
	if keep or add:
		var size := _selection.keep_group(number, add)
		if size > 0:
			_hud.show_message("Group %d: %d selected." % [number, size])
		return
	if _placer.is_placing():
		_placer.cancel_placement()
	_unit_orders.stop_aiming()
	if not _selection.select_group(number):
		return
	var now := Time.get_ticks_msec()
	if number == _last_number and now - _last_number_at < DOUBLE_PRESS_TIME:
		_camera_rig.go_to(_selection.center())
	_last_number = number
	_last_number_at = now


## Go through the workers who have nothing to do, one each time.
func _select_idle_worker() -> void:
	var idle := _construction.idle_workers()
	if idle.is_empty():
		_hud.show_message("No worker is idle.")
		return
	var next := idle[(idle.find(_selection.own_unit) + 1) % idle.size()]
	_look_at_selected(next)


func _look_at_selected(thing: Variant) -> void:
	if _placer.is_placing():
		_placer.cancel_placement()
	_unit_orders.stop_aiming()
	_selection.select(thing)
	_camera_rig.go_to(thing.position)


## A letter presses the button that shows it, as in Warcraft 3. So the same letter can mean
## something else for every selection.
func _press_button_key(key: InputEventKey) -> void:
	var placed := _placer.get_active_data()
	if placed != null and placed.has_front() and key.keycode in [TURN_LEFT_KEY, TURN_RIGHT_KEY]:
		if not _placer.turn(1 if key.keycode == TURN_RIGHT_KEY else -1):
			_hud.show_message("The %s always has the cliff behind it." % placed.display_name)
		return
	if _hud.are_actions_open():
		for action: EntityData in _hud.open_actions():
			if _is_hotkey(key, _hud.key_of(action)):
				_hud.press_action(action)
				return
	if _hud.can_demolish() and _is_hotkey(key, HUD.DEMOLISH_KEY):
		_hud.press_demolish()
		return
	if _hud.are_orders_open():
		for order: Array in HUD.UNIT_ORDERS:
			if _is_hotkey(key, order[2]):
				_on_order_requested(order[0])
				return
		if _is_hotkey(key, HUD.BUILD_KEY):
			_hud.open_build_menu()
			return
	if _hud.are_wall_tools_open():
		for entry: Array in HUD.WALL_TOOLS:
			if _is_hotkey(key, entry[2]):
				_on_wall_tool_requested(entry[0])
				return
	if _hud.is_from_edge_open() and _is_hotkey(key, HUD.FROM_EDGE_KEY):
		_on_from_edge_requested()
		return
	# A building's letter works on every page of the build menu.
	if _hud.is_build_menu_open():
		for data: BuildingData in _placeable_types():
			if _is_hotkey(key, data.hotkey):
				_on_build_requested(data)
				return
		for category: Array in HUD.CATEGORIES:
			if _is_hotkey(key, category[3]):
				_hud.open_category(category[0])
				return


func _is_hotkey(key: InputEventKey, letter: String) -> bool:
	return letter != "" and key.keycode == OS.find_keycode_from_string(letter)


## Toggle NavigationServer navigation debug rendering.
func _toggle_nav_debug(enabled: bool) -> void:
	# Godot 4.3: NavigationServer3D.set_debug_enabled() controls debug rendering.
	# This requires the project to have navigation debug enabled in ProjectSettings
	# (debug/navigation/enable_edge_lines etc.) OR we can set it via server directly.
	NavigationServer3D.set_debug_enabled(enabled)
	_hud.show_message("Navmesh debug: %s. [F12] to toggle." % ("ON" if enabled else "OFF"))


# ---------------------------------------------------------------------------
# Saving and loading
# ---------------------------------------------------------------------------

func _is_loading() -> bool:
	return not _saved.is_empty()


## Everything about the run, in plain values. Every system says what there is to say about
## itself, and anything that follows from the rest is left out.
func _describe_run() -> Dictionary:
	var links := SaveLinks.new()
	_placer.number_buildings(links)
	_unit_manager.number_units(links)
	_horde_manager.number_natives(links)
	return {
		"setup": _setup.save(),
		"campaign": Campaign.current.to_data() if _is_of_campaign() else {},
		"played": _played,
		"map": _map.save(),
		"weather": _weather.save(),
		"vision": _vision.save(),
		"progress": Progress.save(),
		"government": _government.save(),
		"buildings": _placer.save(links),
		# Before the units, who also save what they share with it.
		"walking": _walking_buildings.save(links),
		"units": _unit_manager.save(links),
		"natives": _horde_manager.save(links),
		"repairs": _repairs.save(links),
		"construction": _construction.save(links),
		"upgrades": _upgrades.save(links),
		"improvements": _improvements.save(links),
		"lowering": _lowering.save(links),
		"powers": _powers.save(links),
		"towers": _tower_system.save(links),
		"elevators": _elevators.save(links),
		"training": _training.save(links),
		"forestry": _forestry.save(links),
		"gathering": _gathering.save(links),
		"research": _research.save(links),
		"orbit": _orbit.save(links),
		"mission": _mission.save(),
		"finds": _finds.save(),
		"fire": _fire.save(links),
		"economy": Economy.save(links),
		"groups": _selection.save(links),
		"camera": _camera_rig.save(),
		"interface": _hud.save(),
		"stats": _stats.save(),
		"tutorial": _tutorial.save() if _tutorial != null else {},
		"debug": _debug_mode.save() if _debug_mode != null else {},
	}


## Put up what was saved, in place of the Town Hall and the units of a new run. First everybody
## has to be there, and then they can be told about each other.
func _restore_run() -> void:
	_government.restore(_saved["government"])
	_gathering.brings_gatherers = false
	_placer.restore(_saved["buildings"], _links)
	_unit_manager.bring_back(_saved["units"], _links)

	_repairs.restore(_saved["repairs"], _links)
	_construction.restore(_saved["construction"], _links)
	_upgrades.restore(_saved["upgrades"], _links)
	_improvements.restore(_saved["improvements"], _links)
	_lowering.restore(_saved.get("lowering", {}), _links)
	_powers.restore(_saved["powers"], _links)
	_tower_system.restore(_saved["towers"], _links)
	_unit_manager.restore(_saved["units"], _links)
	_walking_buildings.restore(_saved["walking"], _links)
	_elevators.restore(_saved["elevators"], _links)
	_horde_manager.restore(_saved["natives"], _links)
	_training.restore(_saved["training"], _links)
	_forestry.restore(_saved["forestry"], _links)
	_gathering.restore(_saved["gathering"], _links)
	_orbit.restore(_saved["orbit"], _links)
	_mission.restore(_saved["mission"])
	_finds.restore(_saved["finds"])
	_fire.restore(_saved["fire"], _links)
	Economy.restore(_saved["economy"], _links)
	_research.restore(_saved["research"], _links)   # it may give something back
	BuildingPlacer.restore_health(_saved["buildings"], _links)
	_played = _saved["played"]
	# Older games only have the kills.
	_stats.restore(_saved.get("stats", {"kills": _saved.get("kills", 0)}))
	_saved_at = _played
	_autosave_at = _played + AUTOSAVE_TIME


## The rest, once the interface is there. Time stands still until the player has looked around.
func _show_restored_run() -> void:
	_selection.restore(_saved["groups"], _links)
	_camera_rig.restore(_saved["camera"])
	_hud.restore(_saved["interface"])
	if _debug_mode != null and not _saved["debug"].is_empty():
		_debug_mode.restore(_saved["debug"])
	_vision.look_now()
	_unit_manager.show_all()
	_horde_manager.show_all()
	_fire.bodies.draw(0.0)
	get_tree().paused = true
	_hud.set_paused(true)
	_hud.show_message("The game is loaded. Press Space to go on.")
	_saved = {}
	_links = null


func _is_of_campaign() -> bool:
	return _setup.is_expedition and Campaign.current != null


## Save the run, over the one at a path if there is one. Returns why it didn't work, or "".
func _save_run(title: String, kind: SavedGames.Kind, over: String = "") -> String:
	if not _is_ready:
		return "The game can be saved once the Town Hall has landed."
	if _is_over:
		return "This run is over."
	var at := Telemetry.now()
	var problem := SavedGames.write({
		"name": title, "kind": kind, "title": _setup.title, "is_debug": GameRun.is_debug,
		"campaign": Campaign.current.to_data() if _is_of_campaign() else null,
		"wave": 0 if _horde_manager.get_wave_spawner().waits_for_contact else _mission.current_wave(),
		"seed": _map.run_seed, "played": _played,
	}, _describe_run(), over)
	Telemetry.note("save", at)
	_autosave_at = _played + AUTOSAVE_TIME
	if problem == "":
		_saved_at = _played
	elif kind == SavedGames.Kind.AUTO:
		_hud.show_message(problem, UiArt.RED)
	return problem


## Leaving a run costs nothing: it can be gone on with.
func _save_before_leaving() -> void:
	if (
		GameRun.is_played and Settings.is_on(&"autosave") and _is_ready and not _is_over
		and _played > _saved_at
	):
		_save_run("Left behind", SavedGames.Kind.LEFT)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save_before_leaving()


func _open_saved_games() -> void:
	SavesWindow.open(get_tree(), _save_run, _lost_by_loading())


func _load_quicksave() -> void:
	var head := SavedGames.newest(SavedGames.Kind.QUICK)
	if head.is_empty():
		_hud.show_message("There is no quicksave yet. F6 makes one.", UiArt.RED)
	else:
		SavesWindow.load_game(self, head, _lost_by_loading(), func(problem: String) -> void:
			_hud.show_message(problem, UiArt.RED))


## What the player loses of this run by loading another one or quitting now, as a sentence, or "".
func _lost_by_loading() -> String:
	if not _is_ready or _is_over or _played - _saved_at < JUST_SAVED:
		return ""
	return "You lose the last %s of this run, which aren't saved." % SavesWindow.duration(
		_played - _saved_at)
