## Benchmark — plays the same scenes every time and prints what they cost, to compare before and
## after a change. It is a scene of its own, and the game never uses it:
##
##   Godot --headless --fixed-fps 60 --path . res://scenes/benchmark.tscn
##
## Without a window it measures the scripts. With one, and --disable-vsync in place of
## --headless --fixed-fps 60, also the drawing, and what each part of the picture adds to it.
## After "--" it takes seed=5, natives=500,2000 (how many in each scene), fog, picture (only what
## its parts cost), and frames=10 (to look at each for; fewer without a graphics card).
extends Node

const MAIN: PackedScene = preload("res://scenes/main.tscn")
const SEED: int = 252981
const CROWDS: Array[int] = [0, 500, 1000, 2000]
## The wave whose mix of natives it takes. A late one has all kinds.
const WAVE: int = 9
## Physics ticks to let a scene get going, and to measure.
const WARM_UP: int = 90
const MEASURED: int = 120
## Frames to measure a part of the picture for.
const FRAMES: int = 60
const TOWERS: int = 24
const SQUADS: int = 20
## How far from the Town Hall the natives of the fight start, in cells.
const FIGHT_FROM: float = 26.0
const PARTS_SHOWN: int = 14

var _main: Node3D = null
var _hordes: HordeManager = null
var _units: UnitManager = null
var _mix: Array[EnemyData] = []
var _frames: int = FRAMES


func _ready() -> void:
	seed(1)
	var options := _options()
	var fog: bool = options.has("fog")
	_frames = int(options.get("frames", FRAMES))
	GameRun.is_debug = false
	GameRun.setup = RunSetup.skirmish(
		int(options.get("seed", SEED)),
		RunSetup.EXPLORATION_MISSION if fog else RunSetup.SKIRMISH_MISSION)
	var at := Telemetry.now()
	_main = MAIN.instantiate()
	add_child(_main)
	print("Map of %d cells, seed %s, %s" % [
		BuildGrid.GRID_SIZE, options.get("seed", SEED), "with fog" if fog else "without fog"])
	print("Start: %.0f ms" % ((Telemetry.now() - at) * 0.001))
	_hordes = _main.get_node("HordeManager")
	_units = _main.get_node("UnitManager")
	_hordes.get_wave_spawner().enabled = false
	# Nobody wins.
	BuildGrid.building_damaged.connect(func(building: Node3D, _hp: float) -> void:
		BuildGrid.restore_health(
			building, (building.get_meta("building_data") as BuildingData).full_health()))
	for entry: WaveEntry in _hordes.wave_plan.wave(WAVE).entries:
		for i: int in range(ceili(entry.count / 10.0)):
			_mix.append(entry.enemy)
	_mix.shuffle()
	await _ticks(WARM_UP)

	var crowds: Array = CROWDS
	if options.has("natives"):
		crowds = Array(String(options["natives"]).split(",")).map(func(n: String) -> int: return int(n))
	if not options.has("picture"):
		for crowd: int in crowds:
			await _march(crowd)
	await _set_up_fight(crowds[-1])
	if not options.has("picture"):
		await _measure("%d natives against %d towers and %d squads" % [crowds[-1], TOWERS, SQUADS])
	if DisplayServer.get_name() != "headless":
		await _picture()
	get_tree().quit()


func _options() -> Dictionary:
	var result: Dictionary = {}
	for option: String in OS.get_cmdline_user_args():
		result[option.get_slice("=", 0)] = option.get_slice("=", 1)
	return result


func _ticks(count: int) -> void:
	for i: int in range(count):
		await get_tree().physics_frame


# ---------------------------------------------------------------------------
# Scenes
# ---------------------------------------------------------------------------

## Natives on their way from all settlements.
func _march(count: int) -> void:
	var senders := _hordes.native_buildings.standing.filter(
		func(building: NativeBuilding) -> bool: return SendAbility.of(building.data) != null)
	_hordes.clear_units()
	for i: int in range(count):
		_hordes.spawn(
			_mix[i % _mix.size()], (senders[i % senders.size()] as NativeBuilding).way_out(randf()))
	await _measure("%d natives on their way" % count)


## Natives from all around against towers and squads.
func _set_up_fight(count: int) -> void:
	var town_hall := BuildGrid.get_unique("town_hall")
	var home := town_hall.position
	var placer: BuildingPlacer = _main.get_node("BuildingPlacer")
	var tower := load("res://resources/building_data/tower.tres") as BuildingData
	for i: int in range(TOWERS):
		var spot := home + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / TOWERS) * 9.0
		var cell := BuildGrid.world_to_cell(spot)
		if BuildGrid.is_free(cell) and not Terrain.is_closed(cell):
			var node := placer.build_node(tower, cell)
			placer.buildings_parent.add_child(node)
			BuildGrid.place_building(cell, tower.footprint, node, tower)
	var squad := load("res://resources/unit_data/mauler.tres") as UnitData
	for i: int in range(SQUADS):
		var spot := home + Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 0.5) / SQUADS) * 13.0
		if not Terrain.is_closed(BuildGrid.world_to_cell(spot)):
			_units.spawn(squad, spot, town_hall, spot)
	await _ticks(WARM_UP)
	_hordes.clear_units()
	var tries := 0
	while _hordes.raider_count() < count and tries < count * 20:
		tries += 1
		var spot := home + Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * (
			FIGHT_FROM + randf() * 12.0)
		var cell := BuildGrid.world_to_cell(spot)
		if BuildGrid.contains(cell) and not Terrain.is_closed(cell) and BuildGrid.is_free(cell):
			_hordes.spawn(_mix[tries % _mix.size()], spot)


func _measure(what: String) -> void:
	await _ticks(WARM_UP)
	Telemetry.begin_sample()
	await _ticks(MEASURED)
	_print_summary(what, Telemetry.end_sample())


func _print_summary(what: String, found: Dictionary) -> void:
	print("\n%s: scripts %.2f ms per frame, %.1f ticks each, worst frame %.1f ms" % [
		what, found["scripts"], found["ticks"], found["worst"]])
	if found["gpu"] > 0.0:
		print("  %.1f frames/s, drawing: processor %.2f ms, graphics card %.2f ms, in all %.2f ms" % [
			found["fps"], found["draw"], found["gpu"], found["drawn"]])
	print("  ", found["counts"])
	var parts: Dictionary = found["parts"]
	var names := parts.keys()
	names.sort_custom(func(a: StringName, b: StringName) -> bool: return parts[a] > parts[b])
	for part: StringName in names.slice(0, PARTS_SHOWN):
		print("  %8.2f  %s" % [parts[part], part])


# ---------------------------------------------------------------------------
# The picture
# ---------------------------------------------------------------------------

## What each part of the picture adds: how much less it takes without it, while time stands still.
func _picture() -> void:
	get_tree().paused = true
	var sun: DirectionalLight3D = _main.get_node("Sun")
	var ground: Array[Node] = _main.get_children().filter(
		func(node: Node) -> bool: return node is MeshInstance3D)
	var switches: Array[Array] = [
		["Shadows", func(on: bool) -> void: sun.shadow_enabled = on],
		["Ground", func(on: bool) -> void:
			for node: MeshInstance3D in ground:
				node.visible = on],
		["Trees, rocks and grass", _show.bind("Scenery")],
		["Native settlements", _show.bind("Settlements")],
		["Weather", _show.bind("Weather")],
		["Buildings", _show.bind("Buildings")],
		["Natives", func(on: bool) -> void:
			for node: Node in _hordes.get_children():
				if node is Node3D:
					node.visible = on],
		["Interface", func(on: bool) -> void: _main.get_node("HUD").visible = on],
		["Drone feed", func(on: bool) -> void: Settings.get_node("DroneFeed").visible = on],
	]
	var rig: CameraRig = _main.get_node("CameraRig")
	for zoom: float in [18.0, 60.0]:
		rig.zoom_to(zoom, true)
		var whole := await _sample_picture()
		print("\nThe picture from %d cells away: graphics card %.2f ms, processor %.2f ms, %s" % [
			zoom, whole["gpu"], whole["draw"], whole["counts"]])
		for entry: Array in switches:
			entry[1].call(false)
			var without := await _sample_picture()
			entry[1].call(true)
			print("  %8.2f  %8.2f  %6dk triangles  %5d draw calls  %s" % [
				whole["gpu"] - without["gpu"], whole["draw"] - without["draw"],
				(whole["counts"]["triangles"] - without["counts"]["triangles"]) / 1000,
				whole["counts"]["draw calls"] - without["counts"]["draw calls"], entry[0],
			])


func _show(on: bool, what: String) -> void:
	_main.get_node(what).set("visible", on)


func _sample_picture() -> Dictionary:
	# The times come a few frames late.
	for i: int in range(mini(_frames, 8)):
		await get_tree().process_frame
	Telemetry.begin_sample()
	for i: int in range(_frames):
		await get_tree().process_frame
	return Telemetry.end_sample()
