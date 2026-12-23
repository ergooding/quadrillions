## DepositField — draws the rocks and trees that buildings collect from. Trees sway
## in the wind.
## Loose ones are only scenery to zombies, who walk over and between them.
class_name DepositField
extends Node3D

const ROCK_COLOR := Color(0.50, 0.53, 0.60)
const TRUNK_COLOR := Color(0.30, 0.20, 0.14)
const LEAF_COLOR := Color(0.13, 0.36, 0.30)

## How high above the ground the middle of these meshes is, for a tree of size 1.
const TRUNK_MIDDLE: float = 0.3
const LEAF_MIDDLE: float = 1.1

## Set by main.gd before add_child. Deposits are cell -> resource id.
var deposits: Dictionary = {}
var weather: Weather = null

var _rocks: MultiMesh = null
var _trunks: MultiMesh = null
var _leaves: MultiMesh = null
## How many pieces are drawn in a cell.
const ROCKS: int = 2
const LOOSE_TREES: int = 2
const DENSE_TREES: int = 4

## Cell -> the place of its first piece in the multimeshes.
var _places: Dictionary = {}


func _ready() -> void:
	var rock := SphereMesh.new()
	rock.radius = 0.5
	rock.height = 1.0
	rock.radial_segments = 6
	rock.rings = 2
	var rock_material := StandardMaterial3D.new()
	rock_material.albedo_color = ROCK_COLOR
	_rocks = _add_multimesh(rock, rock_material)

	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.07
	trunk.bottom_radius = 0.1
	trunk.height = 0.6
	# There are thousands of trees, so leave out what can't be seen.
	trunk.radial_segments = 5
	trunk.rings = 0
	trunk.cap_top = false
	trunk.cap_bottom = false
	_trunks = _add_multimesh(trunk, weather.plant_material(TRUNK_COLOR, TRUNK_MIDDLE))

	var leaves := CylinderMesh.new()
	leaves.top_radius = 0.0
	leaves.bottom_radius = 0.42
	leaves.height = 1.3
	leaves.radial_segments = 7
	leaves.rings = 1
	leaves.cap_top = false
	_leaves = _add_multimesh(leaves, weather.plant_material(LEAF_COLOR, LEAF_MIDDLE))

	var counts := {Economy.STONE: 0, Economy.TIMBER: 0}
	for cell: Vector2i in deposits:
		_places[cell] = counts[deposits[cell]]
		counts[deposits[cell]] += _pieces_in(cell)
	_rocks.instance_count = counts[Economy.STONE]
	_trunks.instance_count = counts[Economy.TIMBER]
	_leaves.instance_count = counts[Economy.TIMBER]
	for cell: Vector2i in deposits:
		_place(cell)
	# Every building that comes or goes shapes the ground around it.
	Terrain.reshaped.connect(_on_reshaped)
	Terrain.cleared.connect(_on_cleared)


func _add_multimesh(mesh: Mesh, material: Material) -> MultiMesh:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	var node := MultiMeshInstance3D.new()
	node.multimesh = multimesh
	node.material_override = material
	add_child(node)
	return multimesh


func _on_reshaped(area: Rect2i) -> void:
	for x: int in range(area.position.x, area.end.x):
		for y: int in range(area.position.y, area.end.y):
			if _places.has(Vector2i(x, y)):
				_place(Vector2i(x, y))


## The trees of a dense forest are gone for good.
func _on_cleared(cell: Vector2i) -> void:
	if not _places.has(cell):
		return
	var gone := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
	for i: int in range(_places[cell], _places[cell] + DENSE_TREES):
		_trunks.set_instance_transform(i, gone)
		_leaves.set_instance_transform(i, gone)
	_places.erase(cell)


func _pieces_in(cell: Vector2i) -> int:
	if deposits[cell] == Economy.STONE:
		return ROCKS
	return DENSE_TREES if Terrain.is_closed(cell) else LOOSE_TREES


## Draw the deposit of a cell on the ground, or nothing if it has been built over.
func _place(cell: Vector2i) -> void:
	# Vary each one, but the same way every time.
	var variation := RandomNumberGenerator.new()
	variation.seed = hash(cell)
	var middle := BuildGrid.cell_to_world_center(cell, Vector2i.ONE)
	var is_covered := BuildGrid.is_occupied(cell)
	var count := _pieces_in(cell)
	var first := variation.randf_range(0.0, TAU)
	for piece: int in range(count):
		# Around the middle of the cell, so that they don't stand in each other.
		var way := Vector3.RIGHT.rotated(Vector3.UP, first + (piece + variation.randf_range(-0.2, 0.2)) * TAU / count)
		var at := Terrain.lift(middle + way * variation.randf_range(0.2, 0.42))
		var turn := Basis(Vector3.UP, variation.randf_range(0.0, TAU))
		var i: int = _places[cell] + piece
		if deposits[cell] == Economy.TIMBER:
			var size := 0.0 if is_covered else variation.randf_range(0.6, 1.1)
			var basis := turn.scaled(Vector3.ONE * size)
			_trunks.set_instance_transform(i, Transform3D(basis, at + Vector3(0.0, TRUNK_MIDDLE * size, 0.0)))
			_leaves.set_instance_transform(i, Transform3D(basis, at + Vector3(0.0, LEAF_MIDDLE * size, 0.0)))
		else:
			var size := 0.0 if is_covered else variation.randf_range(0.4, 0.9)
			_rocks.set_instance_transform(i, Transform3D(turn.scaled(Vector3(size, size * 0.7, size)), at))
