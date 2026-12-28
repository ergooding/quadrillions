## Outlines — the dark lines of the comic look, around everything that is a model. One sheet over
## the whole window; outlines.gdshader finds the lines. main.gd adds it.
class_name Outlines
extends MeshInstance3D


func _init() -> void:
	name = "Outlines"
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	mesh = quad
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/effects/outlines.gdshader")
	material.render_priority = Material.RENDER_PRIORITY_MIN
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# It has no place in the world, so it must never count as out of sight.
	extra_cull_margin = 16384.0
