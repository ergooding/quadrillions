## SceneryField — draws what is scattered over the map, such as rocks and trees, as each
## type's data file says. Plants sway in the wind.
## Most of it is only scenery to zombies, who walk over and between it.
class_name SceneryField
extends Node3D

# Set by main.gd before add_child.
var map: MapData = null
var weather: Weather = null

## One multimesh for every part, shared by the types that have it.
var _meshes: Dictionary = {}   # SceneryPart -> MultiMesh

## Cell -> what is drawn there.
var _things: Dictionary = {}
## Cell -> for every part of what stands there, the place of its first piece in the
## multimesh.
var _places: Dictionary = {}


func _ready() -> void:
	var counts: Dictionary = {}   # SceneryPart -> pieces so far
	for y: int in range(BuildGrid.GRID_SIZE):
		for x: int in range(BuildGrid.GRID_SIZE):
			var thing := map.scenery_at(Vector2i(x, y))
			if thing == null or thing.pieces == 0:
				continue
			var firsts := PackedInt32Array()
			for part: SceneryPart in thing.parts:
				var count: int = counts.get(part, 0)
				firsts.append(count)
				counts[part] = count + thing.pieces
			_things[Vector2i(x, y)] = thing
			_places[Vector2i(x, y)] = firsts
	for part: SceneryPart in counts:
		_meshes[part] = _add_multimesh(part, counts[part])
	for cell: Vector2i in _places:
		_place(cell)
	# Every building that comes or goes shapes the ground around it.
	Terrain.reshaped.connect(_on_reshaped)
	Terrain.cleared.connect(_on_cleared)


func _add_multimesh(part: SceneryPart, count: int) -> MultiMesh:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = part.mesh
	multimesh.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.multimesh = multimesh
	node.material_override = part.make_material(weather)
	add_child(node)
	return multimesh


func _on_reshaped(area: Rect2i) -> void:
	for x: int in range(area.position.x, area.end.x):
		for y: int in range(area.position.y, area.end.y):
			if _places.has(Vector2i(x, y)):
				_place(Vector2i(x, y))


## What stood there is gone for good.
func _on_cleared(cells: Array[Vector2i]) -> void:
	for cell: Vector2i in cells:
		if not _places.has(cell):
			continue
		var thing: SceneryData = _things[cell]
		for i: int in range(thing.parts.size()):
			for piece: int in range(thing.pieces):
				_meshes[thing.parts[i]].set_instance_transform(
					_places[cell][i] + piece, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
				)
		_things.erase(cell)
		_places.erase(cell)


## Draw what stands on a cell, or nothing if it has been built over.
func _place(cell: Vector2i) -> void:
	var thing: SceneryData = _things[cell]
	# Vary each one, but the same way every time.
	var variation := RandomNumberGenerator.new()
	variation.seed = hash(cell)
	var middle := BuildGrid.cell_to_world_center(cell, Vector2i.ONE)
	var is_covered := BuildGrid.is_occupied(cell)
	var first := variation.randf_range(0.0, TAU)
	for piece: int in range(thing.pieces):
		# Around the middle of the cell, so that they don't stand in each other.
		var turn := first + (piece + variation.randf_range(-0.2, 0.2)) * TAU / thing.pieces
		var way := Vector3.RIGHT.rotated(Vector3.UP, turn)
		var at := Terrain.lift(middle + way * variation.randf_range(0.2, 0.42))
		var basis := Basis(Vector3.UP, variation.randf_range(0.0, TAU))
		var size := 0.0 if is_covered else variation.randf_range(thing.min_size, thing.max_size)
		basis = basis.scaled(thing.proportions * size)
		for i: int in range(thing.parts.size()):
			var part := thing.parts[i]
			_meshes[part].set_instance_transform(
				_places[cell][i] + piece, Transform3D(basis, at + Vector3(0.0, part.middle * size, 0.0))
			)
