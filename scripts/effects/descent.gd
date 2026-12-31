## Descent — a building that comes down from orbit on its engines. It only looks that way: the
## building itself is placed afterwards.
class_name Descent
extends Node3D

## Emitted when it has touched down.
signal landed

const TIME: float = 2.6
const HEIGHT: float = 70.0
const FIRE_COLOR := Color(1.0, 0.55, 0.15)
const DUST_COLOR := Color(0.62, 0.52, 0.40)

var _look: BuildingLook = null
var _flames: Array[Node3D] = []


## at is the middle of the building on flat ground, and floor the height it will stand at.
static func start(
		parent: Node3D, data: BuildingData, facing: int, at: Vector3, floor_height: float) -> Descent:
	var result := Descent.new()
	result._look = BuildingLook.create(data, facing)
	result.add_child(result._look)
	# The slab belongs to the ground, and would hide the flames.
	result._look.get_node("Slab").visible = false
	result._look.hold("dig", 0.0)
	result._add_engines(data.turned(facing))
	result.position = at + Vector3(0.0, floor_height + HEIGHT, 0.0)
	parent.add_child(result)
	var tween := result.create_tween()
	# It brakes all the way down.
	tween.tween_property(result, "position:y", floor_height, TIME).set_trans(
		Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(result._touch_down)
	return result


func _add_engines(footprint: Vector2i) -> void:
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.34
	cone.height = 1.3
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/fire/flame.gdshader")
	for x: float in [-0.3, 0.3]:
		for z: float in [-0.3, 0.3]:
			var flame := MeshInstance3D.new()
			flame.mesh = cone
			flame.material_override = material
			flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			flame.position = Vector3(footprint.x * x, 0.0, footprint.y * z)
			# The flame's shader draws it upwards from its middle.
			flame.rotation.x = PI
			flame.scale = Vector3(1.3, 2.4, 1.3)
			add_child(flame)
			_flames.append(flame)
	var light := OmniLight3D.new()
	light.light_color = FIRE_COLOR
	light.light_energy = 6.0
	light.omni_range = 14.0
	light.position.y = -1.5
	add_child(light)
	_flames.append(light)


func _touch_down() -> void:
	for flame: Node3D in _flames:
		flame.queue_free()
	_flames.clear()
	var parent := get_parent() as Node3D
	BurstRing.fire(parent, position, 9.0, DUST_COLOR)
	BurstRing.fire(parent, position, 5.0, FIRE_COLOR)
	landed.emit()
