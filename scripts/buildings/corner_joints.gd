## CornerJoints — a post wherever two buildings touch only at a corner.
## Enemies can't squeeze through there, and without the post it looks as if they
## could. Looks only: such corners are closed by themselves.
class_name CornerJoints
extends MultiMeshInstance3D

## How wide it is, beside the post of a wall.
const WIDTH: float = 0.55

# Injected by main.gd before add_child.
var looks: BuildingLooks = null
## The post is one of this wall, and no higher.
var wall: BuildingData = null


func _ready() -> void:
	var model := wall.model.instantiate()
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = (model.get_node("post") as MeshInstance3D).mesh
	model.free()
	material_override = BuildingLook.finished_material(wall.color)
	BuildGrid.buildings_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	var posts: Array[Transform3D] = []
	for cell: Vector2i in BuildGrid.closed_cells():
		# Looking only towards +Y finds every pair once.
		for side: int in [-1, 1]:
			var other := cell + Vector2i(side, 1)
			if (
				not BuildGrid.is_closed_by_building(other)
				or BuildGrid.is_closed_by_building(cell + Vector2i(side, 0))
				or BuildGrid.is_closed_by_building(cell + Vector2i(0, 1))
				or looks.are_joined(BuildGrid.get_building(cell), BuildGrid.get_building(other))
			):
				continue
			# From the lower floor to the lower roof, but never above a wall: a higher post would
			# stand out between towers.
			var floors := [_floor_at(cell), _floor_at(other)]
			var bottom: float = floors.min()
			var top := minf(floors[0] + _height_at(cell), floors[1] + _height_at(other))
			top = minf(top, floors.max() + wall.height)
			posts.append(Transform3D(
				Basis.from_scale(Vector3(WIDTH, (top - bottom) / wall.height, WIDTH)),
				Vector3(cell.x + maxi(side, 0), bottom, cell.y + 1)
			))
	multimesh.instance_count = posts.size()
	for i: int in range(posts.size()):
		multimesh.set_instance_transform(i, posts[i])


func _height_at(cell: Vector2i) -> float:
	var building: Node3D = BuildGrid.get_building(cell)
	return (building.get_meta("building_data") as BuildingData).height


func _floor_at(cell: Vector2i) -> float:
	return BuildingPlacer.floor_of(BuildGrid.get_building(cell))
