## FogLook — darkens on screen what the player doesn't see: a lot where nobody has been, and a
## little where nobody is now. It covers the whole screen and works out where on the map each
## pixel is, so that everything that stands there gets darker, not just the ground.
## Created by main.gd and added as a scene child.
class_name FogLook
extends MeshInstance3D

# Set by main.gd before add_child.
var vision: Vision = null


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	mesh = quad
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/vision/fog.gdshader")
	material.set_shader_parameter("fog", vision.texture)
	material.set_shader_parameter("map_size", float(BuildGrid.GRID_SIZE))
	# After everything else that is transparent.
	material.render_priority = Material.RENDER_PRIORITY_MAX
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# It is always on screen, wherever the camera is.
	custom_aabb = AABB(Vector3(-1000.0, -1000.0, -1000.0), Vector3(3000.0, 3000.0, 3000.0))


func _process(_delta: float) -> void:
	visible = vision.enabled
