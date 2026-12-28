## ModelStage — a model of one type of building, unit or enemy with light on it and a camera in
## front. It has to be in a SubViewport with a world of its own. Portrait and IconStudio use it.
class_name ModelStage
extends Node3D

## Turned a little, so that two sides show.
const ICON_ANGLE: float = 0.5
## Light enough for the dark lines to show.
const BACKGROUND := Color(0.17, 0.215, 0.235)

var _pivot: Node3D = null
var _camera: Camera3D = null


func _init() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = BACKGROUND
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.35, 0.38, 0.38)
	_camera = Camera3D.new()
	_camera.environment = environment
	_camera.fov = 30.0
	add_child(_camera)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-40.0, 35.0, 0.0)
	light.light_energy = 1.3
	light.shadow_enabled = true
	add_child(light)
	add_child(Outlines.new(true))

	_pivot = Node3D.new()
	add_child(_pivot)


func turn_by(angle: float) -> void:
	_pivot.rotate_y(angle)


func turn_to(angle: float) -> void:
	_pivot.rotation.y = angle


## Show a BuildingData, EnemyData or UnitData, or nothing if it is null.
func show_type(data: Resource) -> void:
	for child: Node in _pivot.get_children():
		_pivot.remove_child(child)
		child.queue_free()
	if data == null:
		return

	var model: Node3D = MeshInstance3D.new()
	var material := StandardMaterial3D.new()
	var extent := Vector3.ONE
	if data is BuildingData:
		var building := data as BuildingData
		var look := BuildingLook.create(building)
		look.position.y = -look.top() * 0.5
		look.get_node("Slab").visible = false
		extent = Vector3(building.footprint.x, look.top(), building.footprint.y) * 0.85
		model.free()
		model = look
	elif (data is UnitData or data is EnemyData) and data.get("model") != null:
		var unit := data as EntityData
		(model as MeshInstance3D).mesh = PoseModel.idle_mesh(unit)
		material = null
		(model as MeshInstance3D).material_override = BuildingLook.finished_material(unit.color)
		model.scale = Vector3.ONE * unit.size
		model.position.y = -unit.height * 0.5
		extent = Vector3.ONE * unit.height * 0.75
	elif data is EnemyData or data is UnitData:
		var capsule := CapsuleMesh.new()
		capsule.radius = data.get("radius")
		capsule.height = data.get("height")
		extent = Vector3(capsule.radius * 2.0, capsule.height, capsule.radius * 2.0)
		(model as MeshInstance3D).mesh = capsule
		material.albedo_color = (data.get("color") as Color).lightened(0.15)
	if model is MeshInstance3D and material != null:
		(model as MeshInstance3D).material_override = material
	_pivot.add_child(model)

	var distance := extent.length() * 2.2
	_camera.position = Vector3(0.0, 0.45, 1.0).normalized() * distance
	_camera.basis = Basis.looking_at(-_camera.position)
