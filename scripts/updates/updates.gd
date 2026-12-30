## Updates — looks for a newer release on GitHub when the game starts, and installs it if the
## player says so. An autoload, so that a download goes on during a run. UpdateSlip shows it in
## the main menu. Without a connection nothing happens and nobody is told. It only asks for a
## public list, and sends nothing about the player. The game from the source never looks.
extends Node

signal changed

enum State { NONE, AVAILABLE, LOADING, UNPACKING, READY, FAILED }

const RELEASES: String = "https://api.github.com/repos/ergooding/quadrillions/releases?per_page=20"
## Everything that gets downloaded or opened must begin with this.
const SOURCE: String = "https://github.com/ergooding/quadrillions/releases/"
const FILE_ENDING: String = "-windows.exe"
## The folder in the release, see release/build.sh.
const PACKED: String = "TerrorTopia"
## Made in the folder of the game, so that files only have to be moved.
const WORK_FOLDER: String = ".terrortopia-update"
const PATIENCE: float = 15.0
## A download that stands still for so many seconds has failed.
const LONGEST_STALL: float = 60.0

var state := State.NONE
## The newer release: version, page, address, size and sha256. Empty if there is none.
var release: Dictionary = {}
## Why it failed, for the player.
var problem: String = ""

var _download: HTTPRequest = null
var _still: float = 0.0
var _loaded: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	if not OS.has_feature("template") or not OS.has_feature("windows"):
		return
	_clean_up()
	if Settings.is_on(&"check_updates"):
		_look()


func _process(delta: float) -> void:
	var now := _download.get_downloaded_bytes()
	_still = 0.0 if now != _loaded else _still + delta
	_loaded = now
	if _still > LONGEST_STALL:
		_download.cancel_request()
		_fail("The download stopped.")


## The version of this game, such as "0.4.0".
static func own_version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "")).get_slice("-", 0)


## The newest release in GitHub's list that is newer than a version and can be installed, or {}.
static func newest(list: Variant, than: String) -> Dictionary:
	var best := {}
	var best_version := than
	if not list is Array:
		return best
	for entry: Variant in list:
		if not entry is Dictionary or entry.get("draft") == true:
			continue
		var version := str(entry.get("tag_name", "")).trim_prefix("v")
		if not is_newer(version, best_version) or not entry.get("assets") is Array:
			continue
		for asset: Variant in entry["assets"]:
			if not asset is Dictionary or not str(asset.get("name", "")).ends_with(FILE_ENDING):
				continue
			var address := str(asset.get("browser_download_url", ""))
			var page := str(entry.get("html_url", ""))
			var digest := str(asset.get("digest", ""))
			if (not address.begins_with(SOURCE) or not page.begins_with(SOURCE)
					or not digest.begins_with("sha256:")):
				continue
			best_version = version
			best = {
				"version": version, "page": page, "address": address,
				"size": int(asset.get("size", 0)), "sha256": digest.trim_prefix("sha256:"),
			}
	return best


## Compares numbers such as 0.10.0 and 0.9.1. Anything else is never newer.
static func is_newer(version: String, than: String) -> bool:
	var parts := version.split(".")
	var others := than.split(".")
	for part: String in parts:
		if not part.is_valid_int():
			return false
	for i: int in range(maxi(parts.size(), others.size())):
		var a := parts[i].to_int() if i < parts.size() else 0
		var b := others[i].to_int() if i < others.size() else 0
		if a != b:
			return a > b
	return false


## How much of the download is there, from 0 to 1.
func progress() -> float:
	return clampf(float(_loaded) / maxf(release["size"], 1.0), 0.0, 1.0)


## Download and unpack it. After that, state is READY and restart puts it in place.
func fetch() -> void:
	if state != State.AVAILABLE and state != State.FAILED:
		return
	var work := _work_folder()
	if not UpdateFiles.can_write(_game_folder()):
		_fail("The game's folder can't be changed.")
		return
	UpdateFiles.remove(work)
	if DirAccess.make_dir_recursive_absolute(work) != OK:
		_fail("The game's folder can't be changed.")
		return
	var path := work.path_join(PACKED + FILE_ENDING)
	_download = _request()
	_download.download_file = path
	_download.request_completed.connect(_on_loaded.bind(path))
	_still = 0.0
	_loaded = 0
	if _download.request(release["address"]) != OK:
		_fail("The download didn't start.")
		return
	set_process(true)
	_go_to(State.LOADING)


func cancel() -> void:
	if state == State.LOADING:
		_download.cancel_request()
		_end_download()
		_go_to(State.AVAILABLE)


## Put the new version in place, start it and quit. Only call it where no run gets lost.
func restart() -> void:
	if state != State.READY:
		return
	var work := _work_folder()
	if not UpdateFiles.swap(work.path_join(PACKED), _game_folder(), work.path_join("old")):
		_fail("The new files couldn't be put in place. Nothing has changed.")
		return
	# From here on the files of the running game are gone, so it mustn't load anything more.
	OS.create_process(_game_folder().path_join(UpdateFiles.NEEDED[0]), [])
	get_tree().quit()


func _look() -> void:
	var request := _request()
	request.timeout = PATIENCE
	request.request_completed.connect(
		func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
			request.queue_free()
			if result != HTTPRequest.RESULT_SUCCESS or code != 200:
				return
			var json := JSON.new()
			if json.parse(body.get_string_from_utf8()) != OK:
				return
			release = newest(json.data, own_version())
			if not release.is_empty():
				_go_to(State.AVAILABLE))
	if request.request(RELEASES, ["Accept: application/vnd.github+json"]) != OK:
		request.queue_free()


func _on_loaded(
		result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray,
		path: String) -> void:
	_end_download()
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_fail("The download failed.")
		return
	_go_to(State.UNPACKING)
	# Reading 200 MB takes a moment, so it happens beside the game.
	var sum: Array[String] = [""]
	var task := WorkerThreadPool.add_task(func() -> void: sum[0] = FileAccess.get_sha256(path))
	while not WorkerThreadPool.is_task_completed(task):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	if sum[0] != release["sha256"]:
		_fail("The download is damaged.")
		return
	# It unpacks itself into the folder it is in, without asking.
	var process := OS.create_process(path, ["-y"])
	while process > 0 and OS.is_process_running(process):
		await get_tree().create_timer(0.2).timeout
	var unpacked := _work_folder().path_join(PACKED)
	if process <= 0 or OS.get_process_exit_code(process) != 0 \
			or not FileAccess.file_exists(unpacked.path_join(UpdateFiles.NEEDED[0])):
		_fail("The new version couldn't be unpacked.")
		return
	DirAccess.remove_absolute(path)
	_go_to(State.READY)


func _fail(why: String) -> void:
	_end_download()
	problem = why
	push_warning("Update: " + why)
	_go_to(State.FAILED)


func _end_download() -> void:
	set_process(false)
	if _download != null:
		_download.queue_free()
		_download = null


func _go_to(next: State) -> void:
	state = next
	changed.emit()


func _request() -> HTTPRequest:
	var request := HTTPRequest.new()
	request.use_threads = true
	add_child(request)
	return request


## What the last update left behind. The old game may still be closing, so it tries a few times.
func _clean_up() -> void:
	for wait: float in [0.0, 3.0, 10.0]:
		if wait > 0.0:
			await get_tree().create_timer(wait).timeout
		if state > State.AVAILABLE or UpdateFiles.remove(_work_folder()):
			return


func _game_folder() -> String:
	return OS.get_executable_path().get_base_dir()


func _work_folder() -> String:
	return _game_folder().path_join(WORK_FOLDER)
