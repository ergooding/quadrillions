## Siege — a base with 50 towers behind a ring of walls, and as many locals around it as can be
## alive, as in the largest fights that were played. It says more about big waves than the benchmark,
## because the towers shoot all the time. The game never uses it:
##
##   Godot --headless --fixed-fps 60 --path . res://scenes/siege.tscn
##
## With --fixed-fps 60 it measures what a tick takes. Without it, in real time, it shows whether the
## game keeps up ("speed"). After "--" it takes natives=5000, ticks=240 (how long to measure), and
## steps=8 (how many ticks the game may catch up on per picture), and doctrines=1 to have all of them,
## with every small modifier three times. elements=1 gives the towers cold, lightning, poison and fire
## in turn, and elements=2 has all locals be slowed and poisoned all the time.
extends Node

const MAIN: PackedScene = preload("res://scenes/main.tscn")
const SEED: int = 252981
## The wave whose mix of natives it takes. A late one has all kinds.
const WAVE: int = 9
## How far from the Town Hall the natives start, in cells.
const NEAR: float = 18.0
const FAR: float = 34.0
## Physics ticks to let the fight get going.
const WARM_UP: int = 240
const PARTS_SHOWN: int = 14

var _main: Node3D = null
var _hordes: HordeManager = null
var _mix: Array[EnemyData] = []
var _spots: Array[Vector3] = []
var _home := Vector3.ZERO
var _count: int = HordeManager.MAX_UNITS
var _is_on: bool = false
var _killed: int = 0
var _elements: int = 0


func _ready() -> void:
	seed(1)
	var ticks := 240
	var has_doctrines := false
	for option: String in OS.get_cmdline_user_args():
		var value := int(option.get_slice("=", 1))
		match option.get_slice("=", 0):
			"natives": _count = mini(value, HordeManager.MAX_UNITS)
			"ticks": ticks = value
			"steps": Engine.max_physics_steps_per_frame = value
			"elements": _elements = value
			"doctrines": has_doctrines = value > 0
	GameRun.is_debug = false
	GameRun.setup = RunSetup.skirmish(SEED, RunSetup.SKIRMISH_MISSION)
	if has_doctrines:
		var recipe := load(Campaign.RECIPE) as CampaignRecipe
		for asset: FactionAsset in recipe.doctrines + recipe.modifiers:
			GameRun.setup.assets.append(asset.at_pick(asset.most_picks))
	_main = MAIN.instantiate()
	add_child(_main)
	_hordes = _main.get_node("HordeManager")
	_hordes.get_wave_spawner().enabled = false
	_hordes.unit_killed.connect(func() -> void: _killed += 1)
	# Nobody wins.
	BuildGrid.building_damaged.connect(func(building: Node3D, _hp: float) -> void:
		BuildGrid.restore_health(
			building, BuildGrid.full_health_of(building)))
	for entry: WaveEntry in _hordes.wave_plan.wave(WAVE).entries:
		for i: int in range(ceili(entry.count / 10.0)):
			_mix.append(entry.enemy)
	_mix.shuffle()
	_home = BuildGrid.get_unique("town_hall").position
	_ring("tower", 30, 9.0, 12.0)
	_ring("scatter_tower", 14, 12.0, 14.0)
	_ring("mortar", 6, 6.0, 7.0)
	_ring("wall", 100, 17.0, 17.0)
	if _elements == 1:
		var ids := ["cold", "lightning", "poison", "fire"]
		for building: Node3D in BuildGrid.buildings_by_age():
			if (building.get_meta("building_data") as BuildingData).is_tower():
				var what := load("res://resources/improvement_data/%s.tres" % ids[0]) as ImprovementData
				Improvements.set_levels(building, {what: 1})
				ids.append(ids.pop_front())
	for i: int in range(20000):
		var at := _home + Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(NEAR, FAR)
		var cell := BuildGrid.world_to_cell(at)
		if BuildGrid.contains(cell) and not Terrain.is_closed(cell) and BuildGrid.is_free(cell):
			_spots.append(at)
	await _ticks(60)
	_is_on = true
	await _ticks(WARM_UP)
	_killed = 0
	Telemetry.begin_sample()
	var from := Time.get_ticks_usec()
	await _ticks(ticks)
	_report(Telemetry.end_sample(), ticks / 60.0 / ((Time.get_ticks_usec() - from) / 1e6))
	get_tree().quit()


## Whoever falls is replaced, so that there are always as many.
func _physics_process(_delta: float) -> void:
	if not _is_on:
		return
	while _hordes.units.size() < _count:
		_hordes.spawn(_mix.pick_random(), _spots.pick_random())
		if _elements == 2:
			_hordes.units[-1].suffer(_lasting(), Vector3.ZERO)


## Cold and poison that never end and hardly hurt.
static func _lasting() -> HitEffect:
	var result := HitEffect.new()
	result.slows = 0.25
	result.slow_time = 100000.0
	result.stings = 0.001
	result.sting_time = 100000.0
	return result


func _ticks(count: int) -> void:
	for i: int in range(count):
		await get_tree().physics_frame


func _report(sample: Dictionary, speed: float) -> void:
	var ticks := maxf(sample["ticks"], 0.01)
	print("%d natives: scripts %.2f ms per tick, %.2f ticks per frame, %.0f fps, speed %.0f%%, worst frame %.0f ms, %d killed" % [
		_hordes.units.size(), sample["scripts"] / ticks, sample["ticks"], sample["fps"],
		speed * 100.0, sample["worst"], _killed])
	var parts: Dictionary = sample["parts"]
	var names := parts.keys()
	names.sort_custom(func(a: StringName, b: StringName) -> bool: return parts[a] > parts[b])
	for part: StringName in names.slice(0, PARTS_SHOWN):
		print("  %-40s %.2f ms per tick" % [part, parts[part] / ticks])


## Buildings in a circle, every second one further out.
func _ring(id: String, count: int, near: float, far: float) -> void:
	var placer: BuildingPlacer = _main.get_node("BuildingPlacer")
	var data := load("res://resources/building_data/%s.tres" % id) as BuildingData
	for i: int in range(count):
		var out := near if i % 2 == 0 else far
		var cell := BuildGrid.world_to_cell(
			_home + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / count) * out)
		if BuildGrid.can_place(cell, data.footprint, data) and not Terrain.is_closed(cell):
			var node := placer.build_node(data, cell)
			placer.buildings_parent.add_child(node)
			BuildGrid.place_building(cell, data.footprint, node, data)
