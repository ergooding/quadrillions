## DepositField — draws the rocks and trees that buildings collect from.
## They are only scenery to zombies, who walk over and between them.
class_name DepositField
extends Node3D

const ROCK_COLOR := Color(0.50, 0.53, 0.60)
const TRUNK_COLOR := Color(0.30, 0.20, 0.14)
const LEAF_COLOR := Color(0.13, 0.36, 0.30)

## Cell -> resource id. Set by main.gd before add_child.
var deposits: Dictionary = {}

var _rocks: MultiMesh = null
var _trunks: MultiMesh = null
var _leaves: MultiMesh = null


func _ready() -> void:
	var rock := SphereMesh.new()
	rock.radius = 0.5
	rock.height = 1.0
	rock.radial_segments = 6
	rock.rings = 2
	_rocks = _add_multimesh(rock, ROCK_COLOR)

	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.07
	trunk.bottom_radius = 0.1
	trunk.height = 0.6
	trunk.radial_segments = 6
	_trunks = _add_multimesh(trunk, TRUNK_COLOR)

	var leaves := CylinderMesh.new()
	leaves.top_radius = 0.0
	leaves.bottom_radius = 0.42
	leaves.height = 1.3
	leaves.radial_segments = 7
	_leaves = _add_multimesh(leaves, LEAF_COLOR)

	BuildGrid.buildings_changed.connect(_refresh)
	_refresh()


func _add_multimesh(mesh: Mesh, color: Color) -> MultiMesh:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = deposits.size()
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	var node := MultiMeshInstance3D.new()
	node.multimesh = multimesh
	node.material_override = material
	add_child(node)
	return multimesh


## Show the deposits that have not been built over.
func _refresh() -> void:
	var rocks := 0
	var trees := 0
	for cell: Vector2i in deposits:
		if BuildGrid.is_occupied(cell):
			continue
		# Vary each one, but the same way every time.
		var variation := RandomNumberGenerator.new()
		variation.seed = hash(cell)
		var at := BuildGrid.cell_to_world_center(cell, Vector2i.ONE) + Vector3(
			variation.randf_range(-0.2, 0.2), 0.0, variation.randf_range(-0.2, 0.2)
		)
		var turn := Basis(Vector3.UP, variation.randf_range(0.0, TAU))
		var size := variation.randf_range(0.75, 1.15)
		if deposits[cell] == Economy.TIMBER:
			var basis := turn.scaled(Vector3.ONE * size)
			_trunks.set_instance_transform(trees, Transform3D(basis, at + Vector3(0.0, 0.3 * size, 0.0)))
			_leaves.set_instance_transform(trees, Transform3D(basis, at + Vector3(0.0, 1.1 * size, 0.0)))
			trees += 1
		else:
			_rocks.set_instance_transform(rocks, Transform3D(turn.scaled(Vector3(size, size * 0.7, size)), at))
			rocks += 1
	_rocks.visible_instance_count = rocks
	_trunks.visible_instance_count = trees
	_leaves.visible_instance_count = trees
