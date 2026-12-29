## RecordFolder — keeps a folder of files that the game writes by itself below a size. The oldest
## go first. FightRecorder and Telemetry write into one each.
##
## Files that belong together have the same name up to the first dot, and names that begin with
## the time they were made, so that this is their order.
class_name RecordFolder
extends RefCounted

## In the project's folder, so that whoever works on the game finds them.
const IN_PROJECT: String = "res://telemetry"
## The same for an exported game, which can't write there.
const EXPORTED: String = "user://telemetry"

var path: String = ""
## All files together never take more than this many bytes, and there are never more records.
var most_bytes: int = 0
var most_records: int = 0

## The names of all records, the oldest first, and how many bytes each takes.
var _sizes: Dictionary = {}
var _total: int = 0


func _init(p_path: String, p_most_bytes: int, p_most_records: int) -> void:
	path = p_path
	most_bytes = p_most_bytes
	most_records = p_most_records
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	if not FileAccess.file_exists(path + "/.gdignore"):
		FileAccess.open(path + "/.gdignore", FileAccess.WRITE)   # nothing in it is for the editor
	var files := Array(DirAccess.get_files_at(path))
	files.sort()
	for file: String in files:
		if file.begins_with("2"):   # a year
			var reader := FileAccess.open("%s/%s" % [path, file], FileAccess.READ)
			if reader != null:
				_count(record_of(file), reader.get_length())


static func standard() -> String:
	return IN_PROJECT if OS.has_feature("editor") else EXPORTED


static func record_of(file: String) -> String:
	return file.get_slice(".", 0)


## A name for a new record: the time now.
func new_name() -> String:
	var stamp := Time.get_datetime_string_from_system().replace("T", "_").replace(":", "-")
	var result := stamp
	var number := 2
	while _sizes.has(result):
		result = "%s_%d" % [stamp, number]
		number += 1
	return result


## Delete the oldest records until there is room for more bytes of one. Returns false if there
## is no room even so. Then nothing may be written.
func make_room(record: String, bytes: int) -> bool:
	for old: String in _sizes.keys():
		var count := _sizes.size() + (0 if _sizes.has(record) else 1)
		if _total + bytes <= most_bytes and count <= most_records:
			break
		if old != record:
			remove(old)
	if _total + bytes > most_bytes:
		return false
	_count(record, bytes)
	return true


func remove(record: String) -> void:
	for file: String in DirAccess.get_files_at(path):
		if record_of(file) == record:
			DirAccess.remove_absolute(ProjectSettings.globalize_path("%s/%s" % [path, file]))
	_total -= _sizes.get(record, 0)
	_sizes.erase(record)


func _count(record: String, bytes: int) -> void:
	_sizes[record] = _sizes.get(record, 0) + bytes
	_total += bytes
