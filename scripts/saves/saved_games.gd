## SavedGames — the files that runs are saved in. Each has a short head, which says what it is
## without reading the rest, and the run itself, which main.gd puts together from what every
## system says about itself. GameRun loads one.
##
## A file is written beside the old one and only then takes its place, so that a power cut never
## costs both. It holds only plain values, and no objects, so that a file from somebody else
## can't do anything but describe a run.
class_name SavedGames
extends RefCounted

## LEFT is a run that the player left.
enum Kind { NAMED, QUICK, AUTO, LEFT }

## The first bytes of every file, and the version of what follows. Raise it only if older files
## can no longer be read, and rather let restore cope with what they lack.
const MARK: int = 0x44415551   # "QUAD"
const VERSION: int = 1
const ENDING: String = "run"
## This many stay of the runs that saved themselves, and of those the player left.
const AUTOMATIC_KEPT: int = 3
const LONGEST_NAME: int = 26
const LONGEST_HEAD: int = 1 << 20

## Tests use another folder, so that they leave the player's games alone.
static var folder: String = "user://saves"


## Save a run. head has at least a name and a kind, and gets the rest here. A named game takes the
## place of the one at a path, if there is one. Returns why it didn't work, or "".
static func write(head: Dictionary, run: Dictionary, over: String = "") -> String:
	head = head.duplicate()
	head["saved_at"] = Time.get_unix_time_from_system()
	head["map_size"] = BuildGrid.GRID_SIZE
	var packed := var_to_bytes(run)
	var bytes := packed.compress(FileAccess.COMPRESSION_ZSTD)
	var path := over if over != "" else _new_path(head["kind"])
	DirAccess.make_dir_recursive_absolute(folder)
	var file := FileAccess.open(path + ".new", FileAccess.WRITE)
	if file == null:
		return "The game can't write into its folder (%s)." % error_string(FileAccess.get_open_error())
	file.store_32(MARK)
	file.store_32(VERSION)
	file.store_var(head)
	file.store_64(packed.size())
	file.store_64(bytes.size())
	file.store_buffer(_sum_of(bytes))
	file.store_buffer(bytes)
	var error := file.get_error()
	file.close()
	if error == OK:
		error = DirAccess.rename_absolute(path + ".new", path)
	if error != OK:
		return "The game couldn't be saved (%s)." % error_string(error)
	if head["kind"] in [Kind.AUTO, Kind.LEFT]:
		_drop_old(head["kind"])
	return ""


## The heads of all saved games, the newest first. Each also has its path.
static func all() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for name: String in DirAccess.get_files_at(folder) if DirAccess.dir_exists_absolute(folder) else PackedStringArray():
		if name.get_extension() != ENDING:
			continue
		var head := head_of(folder.path_join(name))
		if not head.is_empty():
			result.append(head)
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["saved_at"] > b["saved_at"])
	return result


## The newest game of the expedition that a campaign has out, or empty.
static func of_expedition(campaign: Campaign) -> Dictionary:
	for head: Dictionary in all():
		if (
			problem(head) == "" and head.get("campaign") is Dictionary
			and campaign.is_same_moment(Campaign.from_data(head["campaign"]))
		):
			return head
	return {}


## What a file says about itself, or empty if it isn't a saved game.
static func head_of(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	return {} if file == null else _read_head(file, path)


## The newest of a kind, or empty.
static func newest(kind: Kind) -> Dictionary:
	for head: Dictionary in all():
		if head["kind"] == kind:
			return head
	return {}


## The run in a file, or empty if it is damaged.
static func read(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or _read_head(file, path).is_empty():
		return {}
	var full_size := file.get_64()
	var size := file.get_64()
	var sum := file.get_buffer(32)
	if size > file.get_length() - file.get_position():
		return {}
	var bytes := file.get_buffer(size)
	if _sum_of(bytes) != sum:
		return {}
	var run: Variant = bytes_to_var(bytes.decompress(full_size, FileAccess.COMPRESSION_ZSTD))
	return run if run is Dictionary else {}


## Why a saved game can't be played, or "".
static func problem(head: Dictionary) -> String:
	if head["version"] > VERSION:
		return "This was saved by a newer version of the game."
	if head["version"] < VERSION or head["map_size"] != BuildGrid.GRID_SIZE:
		return "This was saved by an older version of the game, which can't be played any more."
	return ""


static func delete(path: String) -> void:
	DirAccess.remove_absolute(path)


# ---------------------------------------------------------------------------

static func _read_head(file: FileAccess, path: String) -> Dictionary:
	if file.get_length() < 12 or file.get_32() != MARK:
		return {}
	var version := file.get_32()
	# The size that get_var is about to believe.
	var at := file.get_position()
	var size := file.get_32()
	if size > LONGEST_HEAD or size > file.get_length() - file.get_position():
		return {}
	file.seek(at)
	var head: Variant = file.get_var()
	if not head is Dictionary or not (
		head.get("name") is String and head.get("kind") is int and head.get("saved_at") is float
		and head.get("map_size") is int
	):
		return {}
	head["version"] = version
	head["path"] = path
	return head


static func _new_path(kind: Kind) -> String:
	if kind == Kind.QUICK:
		return folder.path_join("quick.%s" % ENDING)
	var start: String = {Kind.NAMED: "game", Kind.AUTO: "auto", Kind.LEFT: "left"}[kind]
	var number := 1
	while FileAccess.file_exists(folder.path_join("%s_%d.%s" % [start, number, ENDING])):
		number += 1
	return folder.path_join("%s_%d.%s" % [start, number, ENDING])


static func _drop_old(kind: Kind) -> void:
	var same_kind := all().filter(
		func(head: Dictionary) -> bool: return head["kind"] == kind)
	for head: Dictionary in same_kind.slice(AUTOMATIC_KEPT):
		delete(head["path"])


static func _sum_of(bytes: PackedByteArray) -> PackedByteArray:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(bytes)
	return context.finish()
