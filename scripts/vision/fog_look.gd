## FogLook — covers land that nobody has explored with mist, and darkens what nobody sees now. Both are
## sheets over the whole screen that work out where on the map each pixel is, so that everything that
## stands there is hidden or darker, not just the ground. Rain follows the same picture.
## Created by main.gd and added as a scene child.
class_name FogLook
extends Node3D

## After everything else that is transparent, but for the marks of orders and the clouds from above.
## Rain falls in front of the mist.
const PRIORITY: int = Material.RENDER_PRIORITY_MAX - 1
const MIST_PRIORITY: int = PRIORITY - 1
const DARK_PRIORITY: int = PRIORITY - 2

# Set by main.gd before add_child.
## One pixel per cell, as dark as in Vision.
var texture: Texture2D = null
## What is explored at the start, as in Vision.explored_cells.
var explored: PackedByteArray = PackedByteArray()
## Says whether there is fog. Without it there always is, as during the landing.
var vision: Vision = null
var weather: Weather = null

var _dark: ShaderMaterial = null
var _mist: ShaderMaterial = null
var _edge: MistEdge = null


func _ready() -> void:
	_dark = _add_sheet(preload("res://scripts/vision/fog.gdshader"), DARK_PRIORITY)
	_mist = weather.follow(_add_sheet(preload("res://scripts/vision/mist.gdshader"), MIST_PRIORITY))
	_edge = MistEdge.new(_mist, explored)
	_mist.set_shader_parameter("bottom", weather.recipe.cloud_height)
	_show()


func _exit_tree() -> void:
	weather.unfollow(_mist)
	_edge.finish()


func _process(delta: float) -> void:
	if vision != null and vision.enabled and _edge.is_ready():
		_edge.follow(vision.explored_cells())
	_edge.advance(delta)
	_show()


## Follow another picture from now on. The mist draws back from what is explored in it.
func change_to(picture: Texture2D, cells: PackedByteArray) -> void:
	texture = picture
	_dark.set_shader_parameter("fog", picture)
	_mist.set_shader_parameter("fog", picture)
	_edge.follow(cells)


func _show() -> void:
	visible = vision == null or vision.enabled
	weather.hide_rain(texture if visible else null)
	_mist.set_shader_parameter("view_distance", weather.camera_rig.distance())


func _add_sheet(shader: Shader, priority: int) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("fog", texture)
	material.set_shader_parameter("map_size", float(BuildGrid.GRID_SIZE))
	material.render_priority = priority
	var sheet := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	sheet.mesh = quad
	sheet.material_override = material
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# It is always on screen, wherever the camera is.
	sheet.custom_aabb = AABB(Vector3(-1000.0, -1000.0, -1000.0), Vector3(3000.0, 3000.0, 3000.0))
	add_child(sheet)
	return material
