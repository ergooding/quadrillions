## MistEdge — knows how many cells it is from every cell to the nearest one that nobody has explored, for
## the soft edge of the mist. When more was explored, it works that out in the background, and the mist draws
## back from there over a moment. FogLook owns one and tells it what was explored.
class_name MistEdge
extends RefCounted

## Seconds in which the mist draws back.
const FADE: float = 0.7

var _material: ShaderMaterial = null
## What the player had explored when the last distances were asked for, two bytes per cell as in Vision.
var _cells: PackedByteArray = PackedByteArray()
var _found: PackedFloat32Array = PackedFloat32Array()
var _task: int = -1
var _blend: float = 1.0
var _after: ImageTexture = null


## Begins with what is explored already. The material is that of mist.gdshader.
func _init(material: ShaderMaterial, cells: PackedByteArray) -> void:
	_material = material
	_cells = cells
	_after = _texture_of(_distances(cells))
	_material.set_shader_parameter("edge_before", _after)
	_material.set_shader_parameter("edge_after", _after)
	_material.set_shader_parameter("edge_blend", 1.0)


## True if it can take what was explored since.
func is_ready() -> bool:
	return _task < 0 and _blend >= 1.0


## Only while it is ready.
func follow(cells: PackedByteArray) -> void:
	if cells != _cells:
		_cells = cells
		_task = WorkerThreadPool.add_task(func() -> void: _found = _distances(cells))


func advance(delta: float) -> void:
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return
		finish()
		var before := _after
		_after = _texture_of(_found)
		_material.set_shader_parameter("edge_before", before)
		_material.set_shader_parameter("edge_after", _after)
		_blend = 0.0
	elif _blend >= 1.0:
		return
	else:
		_blend = minf(_blend + delta / FADE, 1.0)
	_material.set_shader_parameter("edge_blend", _blend)


## Wait for the work in the background, before this goes away.
func finish() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


static func _distances(cells: PackedByteArray) -> PackedFloat32Array:
	var known := PackedByteArray()
	known.resize(cells.size() / 2)
	for i: int in range(known.size()):
		known[i] = 0 if cells[i * 2 + 1] == 255 else 1
	return MapData.distances(known, 0)


static func _texture_of(distances: PackedFloat32Array) -> ImageTexture:
	return ImageTexture.create_from_image(Image.create_from_data(
		Vision.SIZE, Vision.SIZE, false, Image.FORMAT_RF, distances.to_byte_array()))
