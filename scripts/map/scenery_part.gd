## SceneryPart — one mesh of the look of a scattered thing, such as the trunk of a tree.
## Types that share a part are drawn together.
class_name SceneryPart
extends Resource

@export var mesh: Mesh = null
@export var color: Color = Color.WHITE

## How high above the ground the middle of the mesh is, for a piece of size 1.
@export var middle: float = 0.0

## It sways in the wind, like a plant.
@export var sways: bool = false
## It gives off light of its color.
@export var glows: bool = false


## What to draw it with. Only what sways needs the weather.
func make_material(weather: Weather = null) -> Material:
	if sways:
		return weather.plant_material(color, middle)
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if glows:
		material.emission_enabled = true
		material.emission = color
	return material
