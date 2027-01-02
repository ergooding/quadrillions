## FightRecorder — writes down how the fights of a run went, so that they can be talked about and
## balanced later: who hurt whom, where, and who was where on what ground. Made by main.gd as a
## child (NOT an autoload). It only watches, and nothing in the game depends on it.
##
## A run gets two files. "<time>.fights.gz" has all of it, as one line of JSON after the other.
## "<time>.json" is a short summary with every wave, to find a fight by. What the lines mean is in
## CLAUDE.md in this folder, and scenes/records.tscn reads them.
##
## HordeManager, UnitManager and Fire report every hit with dealt and took. Those are added up,
## and only the sums are written.
class_name FightRecorder
extends Node

## All records together stay below this many bytes, and there are never more of them.
const MOST_BYTES: int = 100 << 20
const MOST_RECORDS: int = 1000
## One run stays below this, so that it can't push out all others. After that only what happens is
## written, and no longer who is where.
const MOST_OF_A_RUN: int = 20 << 20
## Some room for what happens at the end.
const ALL_OF_A_RUN: int = 24 << 20

## Seconds of play between two looks at who is where, in a fight and without one.
const FIGHT_LOOK: float = 1.0
const CALM_LOOK: float = 4.0
const STOCK_LOOK: float = 15.0
## Natives are counted per square of this many cells.
const SQUARE: int = 2
## Lines are written out together, because more at once pack better, after so many seconds of
## play or letters.
const WRITE_TIME: float = 30.0
const WRITE_SIZE: int = 200000
## Shorter runs without a fight aren't kept.
const SHORTEST: float = 60.0

## The kind of attacker that fire is.
const FIRE: StringName = &"fire"

## Tests write somewhere else, and do so although nobody plays.
static var test_folder: String = ""

# Set by main.gd before add_child.
var setup: RunSetup = null
var map: MapData = null
var horde_manager: HordeManager = null
var unit_manager: UnitManager = null
var training: Training = null
var research: Research = null
var government: Government = null
var vision: Vision = null
var improvements: Improvements = null
## Seconds of play since the run began. A loaded run doesn't begin at 0.
var played: float = 0.0

var _folder: RecordFolder = null
var _name: String = ""
var _bytes: int = 0
var _summary_bytes: int = 0
var _lines: PackedStringArray = []
var _letters: int = 0
var _write_left: float = WRITE_TIME
var _started: float = 0.0
var _summary: Dictionary = {}
## The round that is on: all from the start of a wave to the start of the next.
var _round: Dictionary = {}

var _look_left: float = 0.0
var _stock_left: float = 0.0
var _last_look: String = ""
## Since the last look: attacker -> victim -> [damage, killed].
var _dealt: Dictionary = {}
var _took: Dictionary = {}
## The same as square -> [natives killed, damage that the player took].
var _where: Dictionary = {}
var _numbers: Dictionary = {}   # instance id of a unit -> its number
var _last_number: int = 0
var _policies: Array[String] = []


func _ready() -> void:
	Settings.changed.connect(_refresh)
	BuildGrid.building_registered.connect(
		func(building: Node3D, data: BuildingData, _cell: Vector2i) -> void:
			_note_building("built", building, data))
	BuildGrid.site_added.connect(
		func(building: Node3D, data: BuildingData, _cell: Vector2i) -> void:
			_note_building("ordered", building, data))
	BuildGrid.building_settled.connect(
		func(building: Node3D, data: BuildingData, _cell: Vector2i) -> void:
			_note_building("walked", building, data))
	BuildGrid.building_unregistered.connect(func(building: Node3D, data: BuildingData) -> void:
		_note_building("gone", building, data))
	BuildGrid.building_destroyed.connect(_on_building_destroyed)
	BuildGrid.building_upgraded.connect(
		func(building: Node3D, _old: BuildingData, data: BuildingData) -> void:
			_note_building("upgraded", building, data))
	improvements.improved.connect(
		func(building: Node3D, what: ImprovementData, level: int) -> void:
			_note_building("improved", building, building.get_meta("building_data"), {
				"improvement": what.id, "level": level}))
	horde_manager.wave_started.connect(_on_wave_started)
	horde_manager.native_buildings.settlement_destroyed.connect(func(settlement: Settlement) -> void:
		_note("settlement destroyed", {"at": _cell_of(settlement.middle())}))
	vision.settlement_found.connect(func(settlement: Settlement) -> void:
		_note("settlement found", {"at": _cell_of(settlement.middle())}))
	training.unit_trained.connect(func(unit: PlayerUnit) -> void:
		_note("trained", {"what": unit.data.id, "nr": _number_of(unit), "at": _cell_of(unit.position)}))
	unit_manager.unit_lost.connect(_on_unit_lost)
	research.learned.connect(func(tech: TechData) -> void: _note("learned", {"what": tech.id}))
	Progress.changed.connect(_look_at_policies)
	_refresh()


func _exit_tree() -> void:
	_close()


func _notification(what: int) -> void:
	# The player may leave now, or the game may be closed.
	if what == NOTIFICATION_PAUSED and _folder != null:
		_write()


func _refresh() -> void:
	var is_wanted := Settings.is_on(&"record_fights") and GameRun.is_played or test_folder != ""
	if is_wanted and _folder == null:
		_open()
	elif not is_wanted:
		_close()


## The run is over.
func finish(is_won: bool) -> void:
	if _folder == null:
		return
	_look()
	_note("won" if is_won else "lost", {})
	_summary["result"] = "won" if is_won else "lost"
	_write()


# ---------------------------------------------------------------------------
# For those who fight
# ---------------------------------------------------------------------------

## The player's side hurt a native. count is of whoever did it, or null for fire.
func dealt(count: KillCount, victim: EntityData, damage: float, killed: bool, at: Vector3) -> void:
	if _folder == null:
		return
	_add(_dealt, count.by if count != null else FIRE, victim.id, damage, killed)
	if killed:
		_place(at)[0] += 1


## A unit or building of the player's was hurt. by is the type of the native that did it, or null
## for fire.
func took(by: EntityData, victim: EntityData, damage: float, killed: bool, at: Vector3) -> void:
	if _folder == null:
		return
	_add(_took, StringName(by.id) if by != null else FIRE, victim.id, damage, killed)
	_place(at)[1] += damage


## A fight is looked at more often from its first hit on.
func _add(
		sums: Dictionary, by: StringName, victim: String, damage: float, killed: bool) -> void:
	_look_left = minf(_look_left, FIGHT_LOOK)
	if not sums.has(by):
		sums[by] = {}
	var victims: Dictionary = sums[by]
	if not victims.has(victim):
		victims[victim] = [0.0, 0]
	victims[victim][0] += damage
	if killed:
		victims[victim][1] += 1


func _place(at: Vector3) -> Array:
	var square := _square_of(at)
	if not _where.has(square):
		_where[square] = [0, 0.0]
	return _where[square]


# ---------------------------------------------------------------------------
# Looking
# ---------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	played += delta
	if _folder == null:
		return
	_look_left -= delta
	_stock_left -= delta
	_write_left -= delta
	if _look_left <= 0.0:
		_look()
	if _stock_left <= 0.0:
		_stock_left = STOCK_LOOK
		_line({"stock": {
			"money": Economy.amount(Economy.MONEY), "stone": Economy.amount(Economy.STONE),
			"timber": Economy.amount(Economy.TIMBER), "organic": Economy.amount(Economy.ORGANIC),
			"supplies": Economy.amount(Economy.SUPPLIES), "used": Economy.supplies_used,
			"intelligence": Economy.amount(Economy.INTELLIGENCE), "thinking": Economy.intelligence_used,
		}})
	if _write_left <= 0.0 or _letters >= WRITE_SIZE:
		_write()


## Write down who is where, and what happened since the last time.
func _look() -> void:
	var is_fight := not _dealt.is_empty() or not _took.is_empty()
	_look_left = FIGHT_LOOK if is_fight else CALM_LOOK
	if is_fight:
		_sum_up(_dealt, "dealt")
		_sum_up(_took, "took")
		var where: Array = []
		for square: Vector2i in _where:
			where.append_array([square.x, square.y, _where[square][0], roundi(_where[square][1])])
		_line({"dealt": _rounded(_dealt), "took": _rounded(_took), "where": where})
		_dealt = {}
		_took = {}
		_where = {}

	var natives: Dictionary = {}   # type -> square -> how many
	var count := 0
	for native: HordeUnit in horde_manager.units:
		# Those at home stay where the map says.
		if native.is_building() or (native.territory != null and native.chase_left <= 0.0):
			continue
		count += 1
		if not natives.has(native.data.id):
			natives[native.data.id] = {}
		var squares: Dictionary = natives[native.data.id]
		var square := _square_of(native.position)
		squares[square] = squares.get(square, 0) + 1
	_round["most_natives"] = maxi(_round["most_natives"], count)
	_round["most_units"] = maxi(_round["most_units"], unit_manager.units.size())
	var home := BuildGrid.get_unique("town_hall")
	var health := 0.0
	if home != null:
		health = BuildGrid.get_health(home) / BuildGrid.full_health_of(home)
	var walls := _wall_health()
	_round["least_wall_health"] = minf(_round["least_wall_health"], snappedf(walls, 0.01))
	_round["least_home_health"] = minf(_round["least_home_health"], snappedf(health, 0.01))
	if _bytes >= MOST_OF_A_RUN:
		return
	var packed: Dictionary = {}
	for type: String in natives:
		packed[type] = []
		for square: Vector2i in natives[type]:
			packed[type].append_array([square.x, square.y, natives[type][square]])
	var units: Array = []
	for unit: PlayerUnit in unit_manager.units:
		units.append([
			_number_of(unit), unit.data.id, floori(unit.position.x), floori(unit.position.z),
			roundi(unit.hp / unit.max_health() * 100.0)])
	var look := {"natives": packed, "units": units, "home": roundi(health * 100.0),
		"walls": roundi(walls * 100.0)}
	var text := JSON.stringify(look, "", false)
	if text != _last_look:
		_last_look = text
		_line(look)


## The share of their health that all walls have left together, those that are gone left out.
func _wall_health() -> float:
	var has := 0.0
	var full := 0.0
	for building: Node3D in BuildGrid.standing_buildings():
		if (building.get_meta("building_data") as BuildingData).is_wall():
			has += maxf(BuildGrid.get_health(building), 0.0)
			full += BuildGrid.full_health_of(building)
	return has / full if full > 0.0 else 1.0


## Add to the sums of the round.
func _sum_up(sums: Dictionary, what: String) -> void:
	for by: StringName in sums:
		for victim: String in sums[by]:
			var row: Array = sums[by][victim]
			var all: Array = _round[what].get(by, [0, 0])
			_round[what][by] = [all[0] + roundi(row[0]), all[1] + row[1]]
			if what == "dealt":
				_round["killed"] += row[1]


static func _rounded(sums: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for by: StringName in sums:
		result[by] = {}
		for victim: String in sums[by]:
			result[by][victim] = [roundi(sums[by][victim][0]), sums[by][victim][1]]
	return result


# ---------------------------------------------------------------------------
# What happens
# ---------------------------------------------------------------------------

func _note(what: String, more: Dictionary) -> void:
	if _folder == null:
		return
	var line := {"event": what}
	line.merge(more)
	_line(line)


func _note_building(
		what: String, building: Node3D, data: BuildingData, more: Dictionary = {}) -> void:
	# Its footprint is the same when it is gone, but the grid no longer knows it then.
	var area := BuildGrid.footprint_at(building.position, BuildGrid.size_of(building))
	var line := {"what": data.id, "at": [area.position.x, area.position.y, area.size.x, area.size.y]}
	line.merge(more)
	_note(what, line)


func _on_building_destroyed(building: Node3D, data: BuildingData) -> void:
	_note_building("destroyed", building, data)
	if _folder != null:
		_round["lost"][data.id] = _round["lost"].get(data.id, 0) + 1


func _on_unit_lost(unit: PlayerUnit) -> void:
	_note("fell", {
		"what": unit.data.id, "nr": _number_of(unit), "at": _cell_of(unit.position),
		"kills": unit.count.kills})
	_numbers.erase(unit.get_instance_id())
	if _folder != null:
		_round["lost"][unit.data.id] = _round["lost"].get(unit.data.id, 0) + 1


func _on_wave_started(index: int, size: int) -> void:
	if _folder == null:
		return
	_look()
	var types: Dictionary = {}
	for entry: WaveEntry in horde_manager.get_wave_spawner().current_wave().entries:
		types[entry.enemy.id] = types.get(entry.enemy.id, 0) + entry.count
	_begin_round(index + 1, size)
	_note("wave", {
		"nr": index + 1, "size": size, "types": types,
		"called_early": roundi(horde_manager.get_wave_spawner().seconds_skipped),
		"from": horde_manager.get_wave_spawner().current_senders().map(
			func(sender: NativeBuilding) -> Array: return _cell_of(sender.position))})


func _look_at_policies() -> void:
	if _folder == null:
		return
	var now := _policies_now()
	if now != _policies:
		_policies = now
		_note("policies", {"what": now})


func _policies_now() -> Array[String]:
	var result: Array[String] = []
	for decree: DecreeData in government.policies():
		result.append(decree.id)
	return result


func _begin_round(number: int, size: int) -> void:
	if not _round.is_empty():
		_round["to"] = roundi(played)
	_round = {
		"wave": number, "natives": size, "clock": Time.get_time_string_from_system().left(5),
		"from": roundi(played), "to": roundi(played), "most_natives": 0, "most_units": 0,
		"killed": 0, "least_home_health": 1.0, "least_wall_health": 1.0, "dealt": {}, "took": {}, "lost": {},
	}
	_summary["rounds"].append(_round)


# ---------------------------------------------------------------------------
# The files
# ---------------------------------------------------------------------------

func _open() -> void:
	_folder = RecordFolder.new(
		test_folder if test_folder != "" else RecordFolder.standard() + "/fights",
		MOST_BYTES, MOST_RECORDS)
	_name = _folder.new_name()
	_started = played
	_bytes = 0
	_summary_bytes = 0
	_last_look = ""
	_dealt = {}
	_took = {}
	_where = {}
	_policies = _policies_now()
	var spawner := horde_manager.get_wave_spawner()
	_summary = {
		"date": Time.get_date_string_from_system(),
		"clock": Time.get_time_string_from_system().left(5),
		"title": setup.title, "mode": setup.mission.resource_path.get_file().get_basename(),
		"civilization": map.civilization.resource_path.get_file().get_basename(),
		"map_number": map.run_seed, "danger": setup.danger, "shipping": setup.shipping, "debug": GameRun.is_debug,
		"version": _version(), "loaded_at": roundi(played), "result": "left", "packs": "", "rounds": [],
	}
	_round = {}
	_begin_round(
		spawner.current_wave_index() + (0 if spawner.time_to_next_wave() >= 0.0 else 1), 0)

	var first := _summary.duplicate()
	first.erase("rounds")
	first.erase("result")
	first.erase("packs")
	first["known"] = Progress.save().map(
		func(path: String) -> String: return path.get_file().get_basename())
	first["policies"] = _policies
	first["square"] = SQUARE
	_line(first)
	_line({"map": _describe_map()})
	for building: Node3D in BuildGrid.standing_buildings():
		var levels: Dictionary = {}
		var has := Improvements.levels_of(building)
		for one: ImprovementData in has:
			levels[one.id] = has[one]
		_note_building("stands", building, building.get_meta("building_data"),
			{} if levels.is_empty() else {"levels": levels})
	for building: Node3D in BuildGrid.sites():
		_note_building("ordered", building, building.get_meta("building_data"))
	_look()


## The ground, a row of letters for each row of cells. Letters are places in the lists, from "a".
func _describe_map() -> Dictionary:
	var size := BuildGrid.GRID_SIZE
	var ground: PackedStringArray = []
	var things: PackedStringArray = []
	var levels: PackedStringArray = []
	for y: int in range(size):
		var kinds := PackedByteArray()
		var scenery := PackedByteArray()
		var heights := PackedByteArray()
		for x: int in range(size):
			var i := y * size + x
			kinds.append(97 + map.kinds[i])
			scenery.append(97 + map.scenery[i])
			# In quarters of a level, so that ramps show.
			heights.append(97 + clampi(
				roundi(map.heights[y * (size + 1) + x] / map.recipe.level_height * 4.0), 0, 25))
		ground.append(kinds.get_string_from_ascii())
		things.append(scenery.get_string_from_ascii())
		levels.append(heights.get_string_from_ascii())
	return {
		"size": size, "home": [map.home.x, map.home.y],
		"kinds": map.types.map(func(type: TerrainType) -> String: return type.id),
		"closed": map.types.map(func(type: TerrainType) -> bool: return type.is_closed),
		"scenery": map.scenery_types.map(
			func(thing: SceneryData) -> String: return thing.id if thing != null else ""),
		"ground": ground, "things": things, "heights": levels,
		"settlements": map.settlements.map(func(settlement: Settlement) -> Array: return [
			settlement.area.position.x, settlement.area.position.y,
			settlement.area.size.x, settlement.area.size.y]),
		"territories": map.territories.map(func(territory: Territory) -> Array: return [
			roundi(territory.center.x), roundi(territory.center.z), roundi(territory.radius)]),
	}


## Which version of the game this is, because its numbers change: the commit in the project's
## folder, or the version that release/build.sh gave an exported game.
static func _version() -> String:
	if not OS.has_feature("editor"):
		return ProjectSettings.get_setting("application/config/version", "")
	var head := FileAccess.get_file_as_string("res://.git/HEAD").strip_edges()
	if head.begins_with("ref: "):
		var ref := head.trim_prefix("ref: ")
		head = FileAccess.get_file_as_string("res://.git/" + ref).strip_edges()
		if head == "":
			for line: String in FileAccess.get_file_as_string("res://.git/packed-refs").split("\n"):
				if line.ends_with(" " + ref):
					head = line
	return head.left(7)


func _line(line: Dictionary) -> void:
	var timed := {"t": snappedf(played, 0.1)}
	timed.merge(line)
	var text := JSON.stringify(timed, "", false)
	_lines.append(text)
	_letters += text.length()


## Every time a pack of its own is added. Together they still are one gz file, and all until now
## can be read if the game crashes.
func _write() -> void:
	_write_left = WRITE_TIME
	if _lines.is_empty():
		return
	var at := Telemetry.now()
	var pack := ("\n".join(_lines) + "\n").to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP)
	_lines.clear()
	_letters = 0
	_round["to"] = roundi(played)
	_summary["played"] = roundi(played)
	var packs: String = _summary["packs"]
	_summary["packs"] = ("%s %d" % [packs, pack.size()]).strip_edges()
	var summary := JSON.stringify(_summary, "\t", false).to_utf8_buffer()
	if _bytes + pack.size() <= ALL_OF_A_RUN and _folder.make_room(
			_name, pack.size() + summary.size() - _summary_bytes):
		_append(_name + ".fights.gz", pack)
		_bytes += pack.size()
		_summary_bytes = summary.size()
		var file := FileAccess.open("%s/%s.json" % [_folder.path, _name], FileAccess.WRITE)
		if file != null:
			file.store_buffer(summary)
	else:
		_summary["packs"] = packs
	Telemetry.note("fight record", at)


func _append(file_name: String, bytes: PackedByteArray) -> void:
	var path := "%s/%s" % [_folder.path, file_name]
	var file := FileAccess.open(
		path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if file == null:
		push_warning("Fights can't be recorded: %s" % error_string(FileAccess.get_open_error()))
		return
	file.seek_end()
	file.store_buffer(bytes)


func _close() -> void:
	if _folder == null:
		return
	# No last look, because the scene may be half gone.
	_write()
	if played - _started < SHORTEST and _summary["rounds"].all(func(some: Dictionary) -> bool:
		return some["dealt"].is_empty() and some["took"].is_empty()
	):
		_folder.remove(_name)
	_folder = null


# ---------------------------------------------------------------------------

func _number_of(unit: PlayerUnit) -> int:
	var id := unit.get_instance_id()
	if not _numbers.has(id):
		_last_number += 1
		_numbers[id] = _last_number
	return _numbers[id]


static func _cell_of(at: Vector3) -> Array:
	return [floori(at.x), floori(at.z)]


static func _square_of(at: Vector3) -> Vector2i:
	return Vector2i(floori(at.x), floori(at.z)) / SQUARE
