## Takes a picture of the poses that quick.py made, in the light and with the shaders of the game:
##
##   godot --path . res://.claude/skills/add-unit/look.tscn -- /tmp/warden.glb db9e3d 0.85 /tmp/warden.png
##
## The model, the color and size of its data file, and where the picture goes. Then, if you like,
## how many stand in a row (3) and how steep the camera looks down (45).
extends Node3D

const GAP := Vector2(1.9, 2.3)


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	document.append_from_file(args[0], state)
	var meshes := document.generate_scene(state).find_children("*", "MeshInstance3D", true, false)
	meshes.sort_custom(func(a: Node, b: Node) -> bool: return String(a.name) < String(b.name))
	var columns := int(args[4]) if args.size() > 4 else 3
	var tilt := deg_to_rad(float(args[5]) if args.size() > 5 else 45.0)
	_set_the_stage()
	for i: int in range(meshes.size()):
		var pose := MeshInstance3D.new()
		pose.mesh = (meshes[i] as MeshInstance3D).mesh
		pose.material_override = BuildingLook.moving_material(Color(args[1]))
		pose.scale = Vector3.ONE * float(args[2])
		pose.position = Vector3((i % columns - (columns - 1) * 0.5) * GAP.x, 0.0, (i / columns) * GAP.y)
		pose.rotation.y = 0.35
		add_child(pose)
	var middle := Vector3(0.0, 0.5, (ceili(float(meshes.size()) / columns) - 1) * GAP.y * 0.5)
	var camera := Camera3D.new()
	camera.fov = 28.0
	camera.position = middle + Vector3(0.0, sin(tilt), cos(tilt)) * columns * GAP.x * 1.22
	add_child(camera)
	camera.look_at(middle)
	for i: int in range(6):
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(args[3])
	get_tree().quit()


## The light of main.gd.
func _set_the_stage() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.2, 0.26, 0.2)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.35, 0.38, 0.35)
	environment.ambient_light_energy = 0.8
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	add_child(Outlines.new())
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60.0, 60.0)
	ground.mesh = plane
	var soil := StandardMaterial3D.new()
	soil.albedo_color = Color(0.25, 0.3, 0.16)
	ground.material_override = soil
	add_child(ground)
