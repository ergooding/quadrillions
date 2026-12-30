## UpdateFiles — what Updates does with files: unpacked files take the place of those of the
## game while it runs, and go back if that fails halfway. Windows doesn't let anybody change
## or delete a program that runs, but it can be moved, so no second program is needed.
class_name UpdateFiles
extends RefCounted

## What a release must hold, or it isn't put in place.
const NEEDED: PackedStringArray = ["TerrorTopia.exe", "TerrorTopia.pck"]


## Move all files of one folder into another. What had their names there goes to a third one,
## which must be on the same drive. Returns false, with everything as it was, if one of them
## can't be moved.
static func swap(from: String, into: String, old: String) -> bool:
	var names := DirAccess.get_files_at(from)
	for name: String in NEEDED:
		if not names.has(name):
			return false
	if DirAccess.make_dir_recursive_absolute(old) != OK:
		return false
	var moves: Array[PackedStringArray] = []
	for name: String in names:
		if FileAccess.file_exists(into.path_join(name)):
			moves.append(PackedStringArray([into.path_join(name), old.path_join(name)]))
		moves.append(PackedStringArray([from.path_join(name), into.path_join(name)]))
	for i: int in range(moves.size()):
		if DirAccess.rename_absolute(moves[i][0], moves[i][1]) == OK:
			continue
		for back: int in range(i - 1, -1, -1):
			DirAccess.rename_absolute(moves[back][1], moves[back][0])
		return false
	return true


## True if files can be made in a folder. Where programs are installed for everybody, they can't.
static func can_write(folder: String) -> bool:
	var path := folder.path_join("terrortopia-write-test.tmp")
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.close()
	return DirAccess.remove_absolute(path) == OK


## Delete a folder with what is in it. Returns false if something is still in use.
static func remove(folder: String) -> bool:
	if not DirAccess.dir_exists_absolute(folder):
		return true
	for name: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(name))
	for name: String in DirAccess.get_directories_at(folder):
		remove(folder.path_join(name))
	return DirAccess.remove_absolute(folder) == OK
