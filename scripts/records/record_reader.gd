## RecordReader — reads what FightRecorder wrote. A scene of its own, and the game never uses it:
##
##   Godot --headless --path . res://scenes/records.tscn -- <options>
##
## Without options it lists the runs, the newest last, with every wave. "Wave 0" is the time
## before the first one.
##   run=2026-12-28_21-04-33  a run by the beginning of its name. Without it, the newest
##   wave=3                   only that wave, and what happened in it, second by second
##   picture=map.png          draw the map of the run or wave into a file: see _draw_picture
##   folder=C:/somewhere      where the records are, if not in the project
##   last=20                  how many runs to list
extends Node

const STEP: float = 10.0
const SCALE: int = 5
const NATIVES := Color(1.0, 0.45, 0.1)
const UNITS := Color(0.2, 0.85, 1.0)
const BUILDINGS := Color(1.0, 0.95, 0.5)
const LOST := Color(1.0, 0.0, 0.25)
const KILLS := Color(1.0, 1.0, 1.0)

var _folder: String = ""


func _ready() -> void:
	var options: Dictionary = {}
	for option: String in OS.get_cmdline_user_args():
		options[option.get_slice("=", 0)] = option.substr(option.find("=") + 1)
	_folder = options.get("folder", RecordFolder.standard() + "/fights")
	var names := Array(DirAccess.get_files_at(_folder)).filter(
		func(file: String) -> bool: return file.ends_with(".fights.gz")).map(
		func(file: String) -> String: return RecordFolder.record_of(file))
	names.sort()
	if names.is_empty():
		print("No records in %s" % _folder)
	elif options.has("run") or options.has("wave") or options.has("picture"):
		var fitting := names.filter(
			func(some: String) -> bool: return some.begins_with(options.get("run", "")))
		if fitting.is_empty():
			print("There is no run %s" % options["run"])
		else:
			_show_run(fitting[-1], int(options.get("wave", -1)), options.get("picture", ""))
	else:
		for some: String in names.slice(-int(options.get("last", 20))):
			_print_summary(some, -1)
	get_tree().quit()


func _print_summary(run: String, wave: int) -> void:
	var text := FileAccess.get_file_as_string("%s/%s.json" % [_folder, run])
	var summary: Variant = JSON.parse_string(text) if text != "" else null
	if not summary is Dictionary:
		print("%s  (without a summary)" % run)
		return
	print("\n%s  %s, %s, against %s, map %d, danger %s, version %s%s: %s after %s" % [
		run, summary["title"], summary["mode"], summary["civilization"], summary["map_number"],
		summary["danger"], summary["version"], ", debug mode" if summary["debug"] else "",
		summary["result"], _clock(summary.get("played", 0))])
	if summary["loaded_at"] > 0:
		print("  goes on from a saved game at %s" % _clock(summary["loaded_at"]))
	for part: Dictionary in summary["rounds"]:
		if wave >= 0 and part["wave"] != wave:
			continue
		print("  Wave %d at %s (%s to %s): %d natives, %d at once, %d killed. Units %d at most, Town Hall at least %d%%, walls %s" % [
			part["wave"], part["clock"], _clock(part["from"]), _clock(part["to"]), part["natives"],
			part["most_natives"], part["killed"], part["most_units"],
			roundi(part["least_home_health"] * 100.0),
			"%d%%" % roundi(part["least_wall_health"] * 100.0) if part.has("least_wall_health") else "?"])
		if not part["lost"].is_empty():
			print("    lost: ", _counts(part["lost"]))
		if wave >= 0 or not (part["dealt"].is_empty() and part["took"].is_empty()):
			print("    damage and kills by the player: ", _hits(part["dealt"]))
			print("    damage and kills by the natives: ", _hits(part["took"]))


## From the most to the least.
static func _hits(sums: Dictionary) -> String:
	var order := sums.keys()
	order.sort_custom(func(a: String, b: String) -> bool: return sums[a][0] > sums[b][0])
	return ", ".join(order.map(func(by: String) -> String:
		return "%s %d (%d)" % [by, sums[by][0], sums[by][1]]))


static func _counts(numbers: Dictionary) -> String:
	return ", ".join(numbers.keys().map(
		func(what: String) -> String: return "%d %s" % [numbers[what], what]))


static func _clock(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]


## All lines of a run. Godot can only unpack one pack at a time, so the summary says how long
## each is.
func _lines_of(run: String, summary: Dictionary) -> Array[Dictionary]:
	var bytes := FileAccess.get_file_as_bytes("%s/%s.fights.gz" % [_folder, run])
	var result: Array[Dictionary] = []
	var at := 0
	for length: String in String(summary["packs"]).split(" ", false):
		var text := bytes.slice(at, at + int(length)).decompress_dynamic(
			-1, FileAccess.COMPRESSION_GZIP).get_string_from_utf8()
		at += int(length)
		for line: String in text.split("\n", false):
			result.append(JSON.parse_string(line))
	return result


func _show_run(run: String, wave: int, picture: String) -> void:
	_print_summary(run, wave)
	var summary: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string("%s/%s.json" % [_folder, run]))
	var lines := _lines_of(run, summary)
	var part: Array[Dictionary] = []
	var now: int = summary["rounds"][0]["wave"]
	var map: Dictionary = {}
	var standing: Dictionary = {}   # place -> what
	for line: Dictionary in lines:
		if line.has("map"):
			map = line["map"]
			continue
		if line.get("event", "") == "wave":
			now = line["nr"]
		if wave < 0 or now == wave:
			part.append(line)
		elif now < wave:
			_follow_buildings(standing, line)
	if wave >= 0:
		_print_course(part)
	if picture != "":
		_draw_picture(map, standing, part, picture)


static func _follow_buildings(standing: Dictionary, line: Dictionary) -> void:
	match line.get("event", ""):
		"stands", "built", "upgraded":
			standing[line["at"]] = line["what"]
		"destroyed", "gone":
			standing.erase(line["at"])


## What happened, and the hits of every ten seconds.
func _print_course(lines: Array[Dictionary]) -> void:
	var dealt: Dictionary = {}
	var took: Dictionary = {}
	var until := 0.0
	for i: int in range(lines.size()):
		var line := lines[i]
		# What is destroyed is gone first.
		if line.get("event", "") == "gone" and i + 1 < lines.size() and (
			lines[i + 1].get("event", "") == "destroyed" and lines[i + 1]["at"] == line["at"]
		):
			continue
		if line["t"] >= until and not (dealt.is_empty() and took.is_empty()):
			print("  %s  player: %s | natives: %s" % [_clock(until - STEP), _hits(dealt), _hits(took)])
			dealt = {}
			took = {}
		if line["t"] >= until:
			until = (floorf(line["t"] / STEP) + 1.0) * STEP
		if line.has("dealt"):
			_add_up(dealt, line["dealt"])
			_add_up(took, line["took"])
		elif line.has("event"):
			var more := line.duplicate()
			more.erase("t")
			more.erase("event")
			print("  %s  %s %s" % [_clock(line["t"]), line["event"], JSON.stringify(more, "", false)])
	if not (dealt.is_empty() and took.is_empty()):
		print("  %s  player: %s | natives: %s" % [_clock(until - STEP), _hits(dealt), _hits(took)])


## By "attacker > victim".
static func _add_up(sums: Dictionary, line: Dictionary) -> void:
	for by: String in line:
		for victim: String in line[by]:
			var pair := "%s > %s" % [by, victim]
			var old: Array = sums.get(pair, [0, 0])
			sums[pair] = [old[0] + line[by][victim][0], old[1] + line[by][victim][1]]


## The ground in grays, higher is lighter, water and cliffs in blue and dark. On it: buildings
## in yellow and those that were lost in red, natives in orange, the stronger the more of them came
## by, units in light blue, and white dots where natives died, the larger the more.
func _draw_picture(
		map: Dictionary, standing: Dictionary, lines: Array[Dictionary], path: String) -> void:
	var size := int(map["size"])
	var image := Image.create(size * SCALE, size * SCALE, false, Image.FORMAT_RGB8)
	for y: int in range(size):
		for x: int in range(size):
			var kind := int(map["ground"][y].unicode_at(x)) - 97
			var thing := int(map["things"][y].unicode_at(x)) - 97
			var height := int(map["heights"][y].unicode_at(x)) - 97
			var color := Color.from_hsv(0.0, 0.0, 0.14 + 0.015 * height)
			if map["closed"][kind]:
				color = Color(0.05, 0.1, 0.25) if map["kinds"][kind] == "lake" else Color(0.02, 0.02, 0.02)
			elif thing > 0:
				color = color.lerp(Color(0.1, 0.35, 0.12), 0.6)
			image.fill_rect(Rect2i(x * SCALE, y * SCALE, SCALE, SCALE), color)
	var crowds: Dictionary = {}
	var kills: Dictionary = {}
	var lost: Array = []
	var square: int = FightRecorder.SQUARE
	for line: Dictionary in lines:
		_follow_buildings(standing, line)
		if line.get("event", "") == "destroyed":
			lost.append(line["at"])
		for type: String in line.get("natives", {}):
			var row: Array = line["natives"][type]
			for i: int in range(0, row.size(), 3):
				var at := Vector2i(row[i], row[i + 1])
				crowds[at] = crowds.get(at, 0) + row[i + 2]
		var where: Array = line.get("where", [])
		for i: int in range(0, where.size(), 4):
			var at := Vector2i(where[i], where[i + 1])
			kills[at] = kills.get(at, 0) + where[i + 2]
	var most: float = maxf(crowds.values().max() if not crowds.is_empty() else 1.0, 1.0)
	for at: Vector2i in crowds:
		_tint(image, Rect2i(at * square, Vector2i.ONE * square), NATIVES,
			0.12 + 0.6 * sqrt(crowds[at] / most))
	for spot: Array in map["settlements"]:
		_frame(image, Rect2i(spot[0], spot[1], spot[2], spot[3]), NATIVES)
	for at: Array in standing:
		_tint(image, Rect2i(at[0], at[1], at[2], at[3]), BUILDINGS, 0.9)
	for at: Array in lost:
		_tint(image, Rect2i(at[0], at[1], at[2], at[3]), LOST, 0.9)
	for line: Dictionary in lines:
		for unit: Array in line.get("units", []):
			image.fill_rect(Rect2i(
				int(unit[2]) * SCALE + 1, int(unit[3]) * SCALE + 1, SCALE - 2, SCALE - 2), UNITS)
	for at: Vector2i in kills:
		if kills[at] > 0:
			var wide := clampi(roundi(sqrt(kills[at]) * 1.5), 2, square * SCALE)
			image.fill_rect(Rect2i(
				(at * square + Vector2i.ONE * square / 2) * SCALE - Vector2i.ONE * wide / 2,
				Vector2i.ONE * wide), KILLS)
	print("Map: ", path if image.save_png(path) == OK else "couldn't be written")


static func _tint(image: Image, cells: Rect2i, color: Color, strength: float) -> void:
	var area := Rect2i(cells.position * SCALE, cells.size * SCALE).intersection(
		Rect2i(Vector2i.ZERO, image.get_size()))
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			image.set_pixel(x, y, image.get_pixel(x, y).lerp(color, strength))


static func _frame(image: Image, cells: Rect2i, color: Color) -> void:
	for side: Rect2i in [
		Rect2i(cells.position, Vector2i(cells.size.x, 1)),
		Rect2i(cells.position, Vector2i(1, cells.size.y)),
		Rect2i(cells.position + Vector2i(0, cells.size.y - 1), Vector2i(cells.size.x, 1)),
		Rect2i(cells.position + Vector2i(cells.size.x - 1, 0), Vector2i(1, cells.size.y)),
	]:
		_tint(image, side, color, 0.6)
