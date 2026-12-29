## GroundField — the ground on screen, in tiles, so that only what is on screen is drawn. The
## shader lifts their points to the height of the ground. Made by main.gd as a child (NOT an
## autoload).
##
## Most of the map is level, and two triangles are enough for a level cell. GroundMesher (C++, in
## native/src) finds the cells that need more, and Terrain says when the ground has another shape.
class_name GroundField
extends Node3D

const SIZE: int = BuildGrid.GRID_SIZE
## Cells along each side of a tile.
const TILE: int = 24
## Points per cell where the ground isn't level. The same as DETAIL in ground.gdshader.
const DETAIL: int = 4
## The banks of lakes begin this many cells from the water, and are done as far into it.
const BANK: float = 2.5

# Set by main.gd before add_child.
var material: ShaderMaterial = null
## For every cell, how many cells it is to the nearest shore. See main._shore_image.
var shore: Image = null

var _mesher := GroundMesher.new()
var _tiles: Array[MeshInstance3D] = []


func _ready() -> void:
	var uneven := PackedByteArray()
	uneven.resize(SIZE * SIZE)
	var distances := shore.get_data().to_float32_array()
	for i: int in range(uneven.size()):
		uneven[i] = 1 if absf(distances[i]) < BANK else 0
	_mesher.setup(SIZE, TILE, DETAIL, uneven)
	for y: int in range(TILE / 2, SIZE, TILE):
		for x: int in range(TILE / 2, SIZE, TILE):
			_tiles.append(_add(ArrayMesh.new(), Vector2(x, y)))
	# Strips along the edges reach one cell over them, and the shader folds those down into the
	# sides of the map.
	for edge: float in [-0.5, SIZE + 0.5]:
		_add(_strip(Vector2(SIZE + 2, 1)), Vector2(SIZE * 0.5, edge))
		_add(_strip(Vector2(1, SIZE + 2)), Vector2(edge, SIZE * 0.5))
	Terrain.drawn.connect(_take_shape)
	_take_shape()


## Give the tiles whose shape has changed another mesh.
func _take_shape() -> void:
	for i: int in _mesher.take(Terrain.shown_heights()):
		var mesh := _tiles[i].mesh as ArrayMesh
		mesh.clear_surfaces()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _mesher.mesh_of(i))


func _strip(size: Vector2) -> PlaneMesh:
	var result := PlaneMesh.new()
	result.size = size
	result.subdivide_width = int(size.x) * DETAIL - 1
	result.subdivide_depth = int(size.y) * DETAIL - 1
	return result


func _add(mesh: Mesh, at: Vector2) -> MeshInstance3D:
	var result := MeshInstance3D.new()
	result.mesh = mesh
	result.material_override = material
	result.position = Vector3(at.x, 0.0, at.y)
	result.extra_cull_margin = 12.0   # the shader lifts it
	add_child(result)
	return result
