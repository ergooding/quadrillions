## FrontMark — an arrow on the ground that points away from the front of a building. Used by
## PlacementPreview and Selection. It belongs at the middle of the building, at y = 0.
class_name FrontMark
extends Node3D

## Unlike the arrows of the route preview, which are in the colors of the natives.
const COLOR := Color(0.97, 0.97, 0.92)
## How far from the building the arrow begins, how long and wide its head is, and its shaft.
const GAP: float = 0.25
const HEAD := Vector2(1.25, 0.75)
const SHAFT := Vector2(0.48, 0.50)
## Room for the word beside the arrow, whichever way the camera looks.
const LABEL_GAP: float = 1.4
const THICKNESS: float = 0.04
const HEIGHT: float = 0.06

static var _material: ShaderMaterial = null


func _init(data: BuildingData, facing: int) -> void:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = preload("res://scripts/buildings/front_mark.gdshader")
		_material.render_priority = 2
		_material.set_shader_parameter("color", COLOR)
		Terrain.drape(_material)
	rotation.y = BuildingData.angle_of(facing)
	var edge := data.footprint.y * 0.5 + GAP
	var shaft := BoxMesh.new()
	shaft.size = Vector3(SHAFT.x, THICKNESS, SHAFT.y)
	_add(shaft, edge + SHAFT.y * 0.5)
	var head := PrismMesh.new()
	head.size = Vector3(HEAD.x, HEAD.y, THICKNESS)
	_add(head, edge + SHAFT.y + HEAD.y * 0.5).rotation.x = PI * 0.5


func _add(mesh: Mesh, ahead: float) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = _material
	part.extra_cull_margin = 20.0
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.position = Vector3(0.0, HEIGHT, ahead)
	add_child(part)
	return part


## Where a word about the arrow goes, seen from the middle of the building.
static func label_spot(data: BuildingData, facing: int) -> Vector3:
	return BuildingData.ahead(facing) * (data.footprint.y * 0.5 + GAP + SHAFT.y + HEAD.y + LABEL_GAP)
