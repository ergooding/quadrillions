## Tutorial — goes through the steps of a TutorialData during a run and notices when the player
## has done them. The HUD shows them as a PlayerTask, and the quartermaster talks about each through
## its CommsPanel. Created by main.gd in a run that is a lesson, and
## added as a scene child (NOT an autoload).
## It changes nothing about the run: the player can do anything at any time, or end it.
class_name Tutorial
extends Node

## Another step has begun, this one got further, or all of it is over. Ask task again.
signal changed

## Seconds that a step stays after it is done, at least. It also waits for the quartermaster.
const DONE_TIME: float = 3.0
## Seconds between two looks at whether it is done.
const CHECK_INTERVAL: float = 0.1
## How many steps are still listed after they are done.
const DONE_SHOWN: int = 2

const DIRECTIONS: Array[String] = [
	"to the right", "to the lower right", "below", "to the lower left",
	"to the left", "to the upper left", "above", "to the upper right",
]

# Set by main.gd before add_child.
var data: TutorialData = null
var map: MapData = null
var camera_rig: CameraRig = null
var unit_manager: UnitManager = null
var horde_manager: HordeManager = null
var training: Training = null
var research: Research = null
var improvements: Improvements = null
var comms: CommsPanel = null
## What save returned, or empty.
var saved: Dictionary = {}

## How far the camera has moved since the step began, and the largest factor it has zoomed by.
var camera_way: float = 0.0
var camera_zoom: float = 1.0

var is_over: bool = false
## True once the player has done what the step asks for.
var is_step_done: bool = false

var _at: int = 0
var _check_left: float = 0.0
## How far along the step was when it was last looked at.
var _progress: String = ""
var _done_for: float = 0.0
var _camera_at: Vector3 = Vector3.ZERO
var _camera_distance: float = 0.0


func _ready() -> void:
	# The player learns while time stands still, too.
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i: int in range(data.steps.size()):
		if data.steps[i].id == saved.get("step", ""):
			_at = i
	is_over = saved.get("is_over", false)
	is_step_done = saved.get("is_step_done", false)
	_watch_camera()
	if not is_over:
		_talk()
	changed.emit()


func _process(delta: float) -> void:
	if is_over:
		return
	if is_step_done:
		_done_for += delta
		if _done_for >= DONE_TIME and comms.is_quiet():
			go_on()
		return
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_INTERVAL
	camera_way += camera_rig.position.distance_to(_camera_at)
	_camera_at = camera_rig.position
	var zoomed := _distance_of_camera() / _camera_distance
	camera_zoom = maxf(camera_zoom, maxf(zoomed, 1.0 / zoomed))
	if step().check != null and step().check.is_done(self):
		is_step_done = true
		changed.emit()
	elif _progress != _progress_now():
		_progress = _progress_now()
		changed.emit()


func step() -> TutorialStep:
	return data.steps[_at]


## What the player is to do now, or null once it is over.
func task() -> PlayerTask:
	if is_over:
		return null
	var result := PlayerTask.new()
	result.title = step().title
	result.detail = fill_in(step().detail)
	result.progress = _progress_now()
	result.is_done = is_step_done
	result.place = "Lesson %d of %d" % [_at + 1, data.steps.size()]
	for i: int in range(maxi(_at - DONE_SHOWN, 0), _at):
		result.done_before.append(data.steps[i].title)
	if not step().check.is_underway(self):
		result.points_to = step().points_to
	return result


func go_on() -> void:
	if is_over or not is_step_done:
		return
	if _at == data.steps.size() - 1:
		end()
		return
	_at += 1
	is_step_done = false
	_progress = ""
	_done_for = 0.0
	_watch_camera()
	_talk()
	changed.emit()


func end() -> void:
	is_over = true
	comms.hush()
	changed.emit()


## A text of a step, with its placeholders filled in.
func fill_in(text: String) -> String:
	return text.replace("{direction}", _direction())


## True if time stands still, and not only because a window is open.
func is_paused_by_player() -> bool:
	return get_tree().paused and not ModalWindow.is_any_open()


func save() -> Dictionary:
	return {"step": step().id, "is_step_done": is_step_done, "is_over": is_over}


## Where the nearest settlement that stands is from the Town Hall, as on the minimap.
func _direction() -> String:
	var home := Vector2(map.home)
	var best := Vector2.INF
	for settlement: Settlement in map.settlements:
		if not settlement.is_destroyed and settlement.center().distance_to(home) < best.distance_to(home):
			best = settlement.center()
	if not best.is_finite():
		return DIRECTIONS[0]
	return DIRECTIONS[posmod(roundi((best - home).angle() / (TAU / DIRECTIONS.size())), DIRECTIONS.size())]


func _talk() -> void:
	var lines := PackedStringArray()
	for line: String in step().lines:
		lines.append(fill_in(line))
	comms.say(data.speaker, lines)


func _progress_now() -> String:
	return "(under way)" if step().check.is_underway(self) else step().check.progress(self)


func _watch_camera() -> void:
	camera_way = 0.0
	camera_zoom = 1.0
	_camera_at = camera_rig.position
	_camera_distance = _distance_of_camera()


func _distance_of_camera() -> float:
	return camera_rig.get_camera().global_position.distance_to(camera_rig.global_position)
