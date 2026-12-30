## Prototype only: a siege like Evan's recorded ones. Options after "--": natives=3000 seconds=5
extends Node
const MAIN: PackedScene = preload("res://scenes/main.tscn")
var _main: Node3D
var _hordes: HordeManager
var _mix: Array[EnemyData] = []
var _count := 3000
var _home := Vector3.ZERO
var _spots: Array[Vector3] = []
var _hold := false
var _killed := 0

func _ready() -> void:
	seed(1)
	var ticks := 240
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with("natives="): _count = int(option.get_slice("=", 1))
		if option.begins_with("steps="): Engine.max_physics_steps_per_frame = int(option.get_slice("=", 1))
		if option.begins_with("ticks="): ticks = int(option.get_slice("=", 1))
	GameRun.is_debug = false
	GameRun.setup = RunSetup.skirmish(252981, RunSetup.SKIRMISH_MISSION)
	Engine.max_fps = 144
	_main = MAIN.instantiate()
	add_child(_main)
	_hordes = _main.get_node("HordeManager")
	_hordes.get_wave_spawner().enabled = false
	BuildGrid.building_damaged.connect(func(b: Node3D, _hp: float) -> void:
		BuildGrid.restore_health(b, (b.get_meta("building_data") as BuildingData).full_health()))
	_hordes.unit_killed.connect(func() -> void: _killed += 1)
	for entry: WaveEntry in _hordes.wave_plan.wave(9).entries:
		for i: int in range(ceili(entry.count / 10.0)): _mix.append(entry.enemy)
	_mix.shuffle()
	_home = BuildGrid.get_unique("town_hall").position
	_ring("tower", 30, 9.0, 12.0)
	_ring("scatter_tower", 14, 12.0, 14.0)
	_ring("mortar", 6, 6.0, 7.0)
	_ring("wall", 100, 17.0, 17.0)
	for i: int in range(20000):
		var at := _home + Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(18.0, 34.0)
		var cell := BuildGrid.world_to_cell(at)
		if BuildGrid.contains(cell) and not Terrain.is_closed(cell) and BuildGrid.is_free(cell): _spots.append(at)
	for i: int in range(60): await get_tree().physics_frame
	_hold = true
	for i: int in range(240): await get_tree().physics_frame
	_killed = 0
	var checksum := 0.0
	Telemetry.begin_sample()
	var from := Time.get_ticks_usec()
	for i: int in range(ticks): await get_tree().physics_frame
	var real := (Time.get_ticks_usec() - from) / 1e6
	var f := Telemetry.end_sample()
	for u: HordeUnit in _hordes.units: checksum += u.position.x * 0.37 + u.position.z + u.hp
	print("RESULT natives %d buildings %d fps %.1f speed %.0f%% scripts/frame %.2f ticks/frame %.2f scripts/tick %.2f worst %.0f killed %d checksum %.4f" % [
		_hordes.units.size(), _main.get_node("BuildingPlacer").buildings_parent.get_child_count(), f["fps"], ticks / 60.0 / real * 100.0, f["scripts"], f["ticks"], f["scripts"] / maxf(f["ticks"], 0.01), f["worst"], _killed, checksum])
	var parts: Dictionary = f["parts"]
	var names := parts.keys()
	names.sort_custom(func(a: StringName, b: StringName) -> bool: return parts[a] > parts[b])
	print("PARTS/tick ", ", ".join(names.slice(0, 14).map(func(n: StringName) -> String: return "%s %.2f" % [n, parts[n] / maxf(f["ticks"], 0.01)])))
	get_tree().quit()

func _physics_process(_d: float) -> void:
	if not _hold: return
	while _hordes.units.size() < _count:
		_hordes.spawn(_mix[randi() % _mix.size()], _spots[randi() % _spots.size()])

func _ring(id: String, count: int, near: float, far: float) -> void:
	var placer: BuildingPlacer = _main.get_node("BuildingPlacer")
	var data := load("res://resources/building_data/%s.tres" % id) as BuildingData
	for i: int in range(count):
		var spot := _home + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / count) * (near if i % 2 == 0 else far)
		var cell := BuildGrid.world_to_cell(spot)
		if BuildGrid.can_place(cell, data.footprint, data):
			if Terrain.is_closed(cell): continue
			var node := placer.build_node(data, cell)
			placer.buildings_parent.add_child(node)
			BuildGrid.place_building(cell, data.footprint, node, data)
