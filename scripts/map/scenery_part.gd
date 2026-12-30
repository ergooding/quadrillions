## SceneryPart — one mesh of the look of a scattered thing, such as the trunk of a tree.
## Types that share a part are drawn together.
class_name SceneryPart
extends Resource

@export var mesh: Mesh = null
## A model from art/ to use instead of a mesh. It brings its own colors, which are
## multiplied by the color below.
@export var model: PackedScene = null
@export var color: Color = Color.WHITE

## How high above the ground the middle of the mesh is, for a piece of size 1.
@export var middle: float = 0.0

## It sways in the wind, like a plant.
@export var sways: bool = false
## It gives off light of its color.
@export var glows: bool = false


func get_mesh() -> Mesh:
	if model == null:
		return mesh
	var root := model.instantiate()
	var found: Mesh = (root.find_children("*", "MeshInstance3D")[0] as MeshInstance3D).mesh
	root.free()
	return found


## What to draw it with. Only what sways needs the weather.
func make_material(weather: Weather = null) -> Material:
	if sways:
		return weather.plant_material(color, middle)
	if model != null:
		var modeled := ShaderMaterial.new()
		modeled.shader = preload("res://scripts/buildings/building.gdshader")
		modeled.set_shader_parameter("tint", color)
		modeled.set_shader_parameter("skins", BuildingLook.SKINS)
		modeled.set_shader_parameter("made", BuildingLook.MADE)
		modeled.set_shader_parameter("is_scenery", true)
		return modeled
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if glows:
		material.emission_enabled = true
		material.emission = color
	return material
