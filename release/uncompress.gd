## Saves the imported models without Godot's own compression, for release/build.sh. The poses of
## a model are nearly the same, which 7-Zip sees and Godot doesn't, so the download becomes much
## smaller. The unpacked game becomes larger. What was done before is skipped.
extends SceneTree

const FOLDER: String = "res://.godot/imported"


func _init() -> void:
	var failed := 0
	for file: String in DirAccess.get_files_at(FOLDER):
		var path := FOLDER.path_join(file)
		if not file.ends_with(".scn") or _start(path) != "RSCC":
			continue
		var scene := load(path) as PackedScene
		var made := path.trim_suffix(".scn") + ".new.scn"
		if scene == null or ResourceSaver.save(scene, made) != OK:
			printerr("Couldn't save ", path)
			failed += 1
			continue
		DirAccess.rename_absolute(made, path)
		# Godot imports a model again if its result isn't the one it wrote down.
		var note := path.trim_suffix(".scn") + ".md5"
		var source := FileAccess.get_file_as_string(note).get_slice("\n", 0)
		FileAccess.open(note, FileAccess.WRITE).store_string(
			"%s\ndest_md5=\"%s\"\n\n" % [source, FileAccess.get_md5(path)])
	quit(1 if failed > 0 else 0)


func _start(path: String) -> String:
	return FileAccess.open(path, FileAccess.READ).get_buffer(4).get_string_from_ascii()
