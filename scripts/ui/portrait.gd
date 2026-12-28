## Portrait — a small screen showing a slowly turning model of one building or
## unit type, rendered at low resolution to match the interface.
class_name Portrait
extends Control

const TURN_SPEED: float = 0.7

var _viewport: SubViewport = null
var _pivot: Node3D = null
var _camera: Camera3D = null
var _shown: Resource = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.size = Vector2i(size) / UiArt.PIXEL
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)

	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.05, 0.09, 0.08)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.45, 0.50, 0.50)
	_camera = Camera3D.new()
	_camera.environment = environment
	_camera.fov = 30.0
	_viewport.add_child(_camera)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-40.0, 35.0, 0.0)
	light.light_energy = 1.3
	_viewport.add_child(light)

	_pivot = Node3D.new()
	_viewport.add_child(_pivot)


## Show a BuildingData, EnemyData or UnitData, or null for an empty screen.
func show_type(data: Resource) -> void:
	if data == _shown:
		return
	_shown = data
	for child: Node in _pivot.get_children():
		child.queue_free()
	queue_redraw()
	if data == null:
		_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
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
	elif data is UnitData and data.get("model") != null:
		var unit := data as UnitData
		var poses := unit.model.instantiate()
		(model as MeshInstance3D).mesh = (poses.get_node("idle") as MeshInstance3D).mesh
		poses.free()
		material = null
		(model as MeshInstance3D).material_override = BuildingLook.finished_material(unit.color)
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
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS


func _process(delta: float) -> void:
	if _shown != null:
		_pivot.rotate_y(TURN_SPEED * delta)


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	if _shown != null:
		draw_texture_rect(_viewport.get_texture(), rect, false)
	else:
		draw_rect(rect, UiArt.SCREEN)
	# Scan lines, like an old monitor.
	var y := 0.0
	while y < size.y:
		draw_rect(Rect2(0.0, y, size.x, UiArt.PIXEL), Color(0.0, 0.0, 0.0, 0.22))
		y += UiArt.PIXEL * 2.0
