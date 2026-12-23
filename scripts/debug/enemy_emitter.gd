## EnemyEmitter — sends out enemies of one type at a steady rate. Debug mode only.
class_name EnemyEmitter
extends Node3D

const COLOR := Color(1.0, 0.45, 0.1)

# Set by DebugMode before add_child.
var data: EnemyData = null
var cell: Vector2i = Vector2i.ZERO
## Enemies per second.
var rate: float = 1.0
var horde_manager: HordeManager = null
var camera: Camera3D = null

var _due: float = 0.0
var _spike: MeshInstance3D = null
var _label: MapLabel = null


func _ready() -> void:
	position = BuildGrid.cell_to_world_center(cell, Vector2i.ONE)
	add_child(Selection.make_ring(0.6, 0.08, COLOR))
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = 0.35
	mesh.height = 1.2
	mesh.radial_segments = 6
	var material := StandardMaterial3D.new()
	material.albedo_color = COLOR
	material.emission_enabled = true
	material.emission = COLOR
	_spike = MeshInstance3D.new()
	_spike.mesh = mesh
	_spike.material_override = material
	add_child(_spike)
	_label = MapLabel.create(camera, COLOR)
	add_child(_label)


## False while a building stands on it. Nothing comes out then.
func is_clear() -> bool:
	return BuildGrid.is_free(cell)


## It runs while time is stopped too, so that the label follows the camera.
func _process(delta: float) -> void:
	_spike.position.y = Terrain.height_at(position) + 0.6
	_label.show_at(
		Terrain.lift(position) + Vector3(0.0, 1.7, 0.0),
		DebugMode.rate_text(rate) if is_clear() else "Covered"
	)
	if get_tree().paused or not is_clear():
		return
	_due += delta * rate
	while _due >= 1.0:
		_due -= 1.0
		if not horde_manager.spawn(data, random_spot(cell)):
			_due = 0.0   # the map is full
			return


## Spots for a batch, close together on ground that is open from here, so that
## nobody starts behind a wall.
func spots(count: int) -> Array[Vector3]:
	var cells: Array[Vector2i] = [cell]
	var seen: Dictionary = {cell: true}
	var next := 0
	while next < cells.size() and cells.size() * 3 < count:
		for way: Vector2i in [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN]:
			var at := cells[next] + way
			if not seen.has(at) and BuildGrid.is_free(at):
				seen[at] = true
				cells.append(at)
		next += 1
	var result: Array[Vector3] = []
	for i: int in range(count):
		result.append(random_spot(cells[i % cells.size()]))
	return result


static func random_spot(at: Vector2i) -> Vector3:
	return Vector3(at.x + randf_range(0.2, 0.8), 0.0, at.y + randf_range(0.2, 0.8))
