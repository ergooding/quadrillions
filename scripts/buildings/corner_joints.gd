## CornerJoints — a post wherever two buildings touch only at a corner.
## Enemies can't squeeze through there, and without the post it looks as if they
## could. Looks only: such corners are closed by themselves.
class_name CornerJoints
extends MultiMeshInstance3D

const COLOR := Color(0.40, 0.40, 0.42)
const WIDTH: float = 0.42


func _ready() -> void:
	var post := BoxMesh.new()
	post.size = Vector3(WIDTH, 1.0, WIDTH)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = post
	var material := StandardMaterial3D.new()
	material.albedo_color = COLOR
	material_override = material
	BuildGrid.buildings_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	var posts: Array[Transform3D] = []
	for cell: Vector2i in BuildGrid.occupied_cells():
		# Looking only towards +Y finds every pair once.
		for side: int in [-1, 1]:
			var other := cell + Vector2i(side, 1)
			if (
				not BuildGrid.is_occupied(other)
				or BuildGrid.is_occupied(cell + Vector2i(side, 0))
				or BuildGrid.is_occupied(cell + Vector2i(0, 1))
				# Walls reach out to each other by themselves.
				or (_joins_up(cell) and _joins_up(other))
			):
				continue
			# From the lower floor to the lower roof.
			var bottom := minf(_floor_at(cell), _floor_at(other))
			var height := minf(
				_floor_at(cell) + _height_at(cell), _floor_at(other) + _height_at(other)
			) - bottom
			var corner := Vector3(cell.x + maxi(side, 0), bottom + height * 0.5, cell.y + 1)
			posts.append(Transform3D(
				Basis(Vector3.UP, PI * 0.25) * Basis.from_scale(Vector3(1.0, height, 1.0)), corner
			))
	multimesh.instance_count = posts.size()
	for i: int in range(posts.size()):
		multimesh.set_instance_transform(i, posts[i])


func _joins_up(cell: Vector2i) -> bool:
	return BuildingLook.of(BuildGrid.get_building(cell)).joins_up()


func _height_at(cell: Vector2i) -> float:
	var building: Node3D = BuildGrid.get_building(cell)
	return (building.get_meta("building_data") as BuildingData).height


func _floor_at(cell: Vector2i) -> float:
	return BuildingPlacer.floor_of(BuildGrid.get_building(cell))
