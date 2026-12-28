## TelemetryMark — sits behind a system in the scene and tells Telemetry when it is done with a
## frame or a physics tick. Nodes take their turns in the order of the scene.
class_name TelemetryMark
extends Node

const LAST_PRIORITY: int = 1000

## The system before it.
var part: StringName = &""


static func create(p_part: StringName) -> TelemetryMark:
	var result := TelemetryMark.new()
	result.part = p_part
	result.name = "Mark" + p_part
	return result


## Behind everything, for what has no mark of its own, such as explosions.
static func create_last() -> TelemetryMark:
	var result := create(&"Everything else")
	result.process_priority = LAST_PRIORITY
	result.process_physics_priority = LAST_PRIORITY
	return result


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	Telemetry.pass_mark(part)


func _physics_process(_delta: float) -> void:
	Telemetry.pass_mark(part)
