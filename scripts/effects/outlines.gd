## Outlines — the dark lines of the comic look, around everything that is a model. One sheet over
## everything that a camera sees; outlines.gdshader finds the lines. main.gd and ModelStage add it.
class_name Outlines
extends MeshInstance3D


## For a small picture of one model, lines are thicker for its size and don't fade with the
## distance.
func _init(is_picture: bool = false) -> void:
	name = "Outlines"
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	mesh = quad
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/effects/outlines.gdshader")
	if is_picture:
		material.set_shader_parameter("width", 6.0)
		material.set_shader_parameter("faded", 1.0)
	material.render_priority = Material.RENDER_PRIORITY_MIN
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# It has no place in the world, so it must never count as out of sight.
	extra_cull_margin = 16384.0
