## Telemetry — measures where the time of every frame goes. An autoload: TelemetryView (F4) shows
## what it finds, and during a run it writes a file with one line of JSON per second.
##
## Nothing has to be done to have a system measured: watch puts a TelemetryMark behind every
## system under main.gd, and the time between two marks belongs to the system between them. To
## see more of a system, take the time with now and hand it to lap. Work that isn't done every
## frame, or runs in the background, goes to note.
##
## Between the start of a frame and the next there are, in this order: the _process of all
## nodes, what they deferred along with the _draw of the interface, the drawing of the world, and
## the physics ticks.
extends Node

## Emitted twice a second with a new summary, while anybody wants to know.
signal measured

## Seconds that a summary is about, and seconds per line in the file.
const VIEW_TIME: float = 0.5
const LINE_TIME: float = 1.0
## A frame that takes longer than this is written down with what it was busy with, in milliseconds.
const HITCH: float = 40.0
## The oldest files go first when there are more than this many, or bytes in them.
const MOST_FILES: int = 20
const MOST_BYTES: int = 100 << 20
## A run that is left open for days stops writing after so many bytes.
const MOST_OF_A_RUN: int = 40 << 20
## The files are written out every so many lines, in case the game crashes.
const LINES_PER_FLUSH: int = 5

## What isn't a system.
const DEFERRED: StringName = &"Deferred and _draw"


## Adds up frames.
class Sum:
	var frames: int = 0
	var ticks: int = 0
	var time: int = 0
	var worst: int = 0
	var worst_parts: Dictionary = {}
	var parts: Dictionary = {}   # name -> microseconds
	var gpu: float = 0.0
	var draw: float = 0.0
	var drawn: int = 0

	func add(
			frame: Dictionary, took: int, ticked: int, p_draw: float, p_gpu: float,
			p_drawn: int) -> void:
		frames += 1
		ticks += ticked
		time += took
		draw += p_draw
		gpu += p_gpu
		drawn += p_drawn
		for part: StringName in frame:
			parts[part] = parts.get(part, 0) + frame[part]
		if took > worst:
			worst = took
			worst_parts = frame

	## Milliseconds per frame.
	func per_frame(usec: int) -> float:
		return usec * 0.001 / maxi(frames, 1)


## The last summary. In milliseconds per frame: "frame", "worst", "scripts", "draw" (what the
## processor does for the picture), "gpu", "drawn" (from start to end of drawing, with every wait
## for the graphics card and the screen) and "parts" as name -> time. Also "fps", physics "ticks"
## per frame, and "counts".
var summary: Dictionary = {}

## True while anything is measured.
var _is_on: bool = false
## When the last mark was passed, in microseconds.
var _mark: int = 0
var _frame_start: int = 0
var _frame: Dictionary = {}   # name -> microseconds, in this frame
var _ticks: int = 0
## How long the last frame took to draw, in microseconds.
var _draw_start: int = 0
var _drawn: int = 0
var _view_sum := Sum.new()
var _line_sum := Sum.new()
## Or null. See begin_sample.
var _sample: Sum = null

var _scene: Node = null
## Returns what there is a lot of, as name -> number.
var _count: Callable = Callable()
var _facts: Dictionary = {}
var _file: FileAccess = null
var _folder: RecordFolder = null
var _name: String = ""
## Bytes in the file, and of those that wait to be written.
var _written: int = 0
var _unwritten: int = 0
var _lines: int = 0
var _started: int = 0
## What was noted before there was a file.
var _notes: Array[Dictionary] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Before all others, and the last mark after them.
	process_priority = -TelemetryMark.LAST_PRIORITY
	process_physics_priority = -TelemetryMark.LAST_PRIORITY
	RenderingServer.frame_pre_draw.connect(func() -> void:
		pass_mark(DEFERRED)
		_draw_start = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void:
		_drawn = Time.get_ticks_usec() - _draw_start)
	add_child(TelemetryMark.create_last())
	add_child(TelemetryView.new())
	Settings.changed.connect(_refresh)
	_refresh()
	_mark_autoloads.call_deferred()


func _exit_tree() -> void:
	_close()


# ---------------------------------------------------------------------------
# For whoever is measured
# ---------------------------------------------------------------------------

static func now() -> int:
	return Time.get_ticks_usec()


## Count the time since a moment as a part of a system, named "System/part". Returns the time
## now, for the next part. It is contained in the time of the system.
func lap(part: StringName, since: int) -> int:
	var at := Time.get_ticks_usec()
	if _is_on:
		_frame[part] = _frame.get(part, 0) + at - since
	return at


## Write down that some work is done that took since a moment. Any thread can call this. Returns
## the time now.
func note(what: String, since: int) -> int:
	var at := Time.get_ticks_usec()
	_note.call_deferred({"job": what, "ms": snappedf((at - since) * 0.001, 0.01)})
	return at


## A run has been set up. facts are written once, and count is asked every second.
func watch(scene: Node, facts: Dictionary, count: Callable) -> void:
	_scene = scene
	_facts = facts
	_count = count
	_put_marks(scene, scene.name)
	scene.tree_exiting.connect(func() -> void:
		_close()
		_scene = null
		_count = Callable())
	_line_sum = Sum.new()
	if Settings.is_on(&"record_performance"):
		_open()
	_notes.clear()


## The run is about to be left. Writes down at once what has gone, because the game once froze there
## without a trace (#116): the last line says how far it got.
func leave() -> void:
	if _file == null or _scene == null:
		return
	_note_leaving("begins")
	for node: Node in _scene.get_children():
		if not node is TelemetryMark:
			node.tree_exiting.connect(_note_leaving.bind(String(node.name)), CONNECT_ONE_SHOT)


func _note_leaving(what: String) -> void:
	if _file != null:
		_note({"leaving": what})
		_file.flush()


## Start to add up what the Benchmark wants to know.
func begin_sample() -> void:
	_sample = Sum.new()


## The summary since begin_sample.
func end_sample() -> Dictionary:
	var result := _summary_of(_sample)
	_sample = null
	return result


## Everything since the last mark belongs to a part.
func pass_mark(part: StringName) -> void:
	var at := Time.get_ticks_usec()
	if _is_on:
		_frame[part] = _frame.get(part, 0) + at - _mark
	_mark = at


# ---------------------------------------------------------------------------
# Measuring
# ---------------------------------------------------------------------------

func _refresh() -> void:
	_is_on = Settings.is_on(&"record_performance") or Settings.is_on(&"show_performance")
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), _is_on)
	set_process(_is_on)
	set_physics_process(_is_on)
	_frame_start = 0
	_view_sum = Sum.new()
	_line_sum = Sum.new()
	if not Settings.is_on(&"record_performance"):
		_close()
	elif _file == null and _scene != null:
		_open()


## The autoloads come before the scene.
func _mark_autoloads() -> void:
	for node: Node in get_tree().root.get_children():
		if node != self and node != get_tree().current_scene:
			node.add_sibling(TelemetryMark.create(node.name))


## Behind every child that has a name. Those without are looks that take no time, or come and
## go; they count for the next.
func _put_marks(scene: Node, scene_name: StringName) -> void:
	for node: Node in scene.get_children():
		if not String(node.name).begins_with("@") and not node is TelemetryMark:
			node.add_sibling(TelemetryMark.create(node.name))
	# What the scene does itself.
	var own := TelemetryMark.create(scene_name)
	scene.add_child(own)
	scene.move_child(own, 0)


func _physics_process(_delta: float) -> void:
	_ticks += 1
	_mark = Time.get_ticks_usec()


func _process(_delta: float) -> void:
	var at := Time.get_ticks_usec()
	_mark = at
	if _frame_start > 0:
		var took := at - _frame_start
		var viewport := get_viewport().get_viewport_rid()
		var draw := (
			RenderingServer.viewport_get_measured_render_time_cpu(viewport)
			+ RenderingServer.get_frame_setup_time_cpu())
		var gpu := RenderingServer.viewport_get_measured_render_time_gpu(viewport)
		_view_sum.add(_frame, took, _ticks, draw, gpu, _drawn)
		_line_sum.add(_frame, took, _ticks, draw, gpu, _drawn)
		if _sample != null:
			_sample.add(_frame, took, _ticks, draw, gpu, _drawn)
	_frame_start = at
	_frame = {}
	_ticks = 0
	if _view_sum.time >= VIEW_TIME * 1000000.0:
		summary = _summary_of(_view_sum)
		_view_sum = Sum.new()
		measured.emit()
	if _line_sum.time >= LINE_TIME * 1000000.0:
		if _file != null:
			_write_line(_line_of(_line_sum))
		_line_sum = Sum.new()


func _summary_of(sum: Sum) -> Dictionary:
	var parts: Dictionary = {}
	var scripts := 0
	for part: StringName in sum.parts:
		parts[part] = sum.per_frame(sum.parts[part])
		if not "/" in part:
			scripts += sum.parts[part]
	return {
		"fps": sum.frames * 1000000.0 / maxi(sum.time, 1),
		"frame": sum.per_frame(sum.time),
		"worst": sum.worst * 0.001,
		"scripts": sum.per_frame(scripts),
		"draw": sum.draw / maxi(sum.frames, 1),
		"gpu": sum.gpu / maxi(sum.frames, 1),
		"drawn": sum.per_frame(sum.drawn),
		"ticks": float(sum.ticks) / maxi(sum.frames, 1),
		"parts": parts,
		"counts": _counts(),
	}


func _counts() -> Dictionary:
	var result: Dictionary = {}
	if _count.is_valid():
		result = _count.call()
	result["draw calls"] = RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	result["triangles"] = RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	result["video MB"] = RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576
	result["memory MB"] = OS.get_static_memory_usage() / 1048576
	result["nodes"] = get_tree().get_node_count()
	return result


# ---------------------------------------------------------------------------
# The file
# ---------------------------------------------------------------------------

func _open() -> void:
	_close()
	_folder = RecordFolder.new(RecordFolder.standard(), MOST_BYTES, MOST_FILES)
	_name = _folder.new_name()
	_folder.make_room(_name, 0)
	_written = 0
	_unwritten = 0
	_file = FileAccess.open("%s/%s.jsonl" % [_folder.path, _name], FileAccess.WRITE)
	if _file == null:
		push_warning("Telemetry can't be written: %s" % error_string(FileAccess.get_open_error()))
		return
	_started = Time.get_ticks_msec()
	var first := {
		"processor": OS.get_processor_name(),
		"cores": OS.get_processor_count(),
		"graphics": RenderingServer.get_video_adapter_name(),
		"window": str(get_window().size),
		"settings": {
			"feed": Settings.is_on(&"feed_on"),
			"full_screen": Settings.is_on(&"full_screen"),
		},
	}
	first.merge(_facts)
	_write_line(first)
	for entry: Dictionary in _notes:
		_write_line(entry)
	_notes.clear()


func _close() -> void:
	if _file != null:
		_file.close()
		_file = null


func _note(entry: Dictionary) -> void:
	if _file != null:
		entry["t"] = _time()
		_write_line(entry)
	elif _scene == null:
		_notes.append(entry)


func _time() -> float:
	return snappedf((Time.get_ticks_msec() - _started) * 0.001, 0.1)


func _line_of(sum: Sum) -> Dictionary:
	var line := {"t": _time(), "paused": get_tree().paused}
	line.merge(_summary_of(sum))
	line["parts"] = _rounded(line["parts"])
	for key: String in ["fps", "frame", "worst", "scripts", "draw", "gpu", "drawn", "ticks"]:
		line[key] = snappedf(line[key], 0.01)
	if line["worst"] > HITCH:
		var parts: Dictionary = {}
		for part: StringName in sum.worst_parts:
			parts[part] = sum.worst_parts[part] * 0.001
		line["worst_parts"] = _rounded(parts)
	return line


## Without what takes next to no time.
static func _rounded(parts: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for part: StringName in parts:
		if parts[part] >= 0.01:
			result[part] = snappedf(parts[part], 0.01)
	return result


func _write_line(line: Dictionary) -> void:
	if _file == null:
		return
	var text := JSON.stringify(line, "", false)
	_file.store_line(text)
	_unwritten += text.length() + 1
	_lines += 1
	if _lines % LINES_PER_FLUSH == 0:
		_file.flush()
		_written += _unwritten
		if not _folder.make_room(_name, _unwritten) or _written > MOST_OF_A_RUN:
			_close()
		_unwritten = 0
