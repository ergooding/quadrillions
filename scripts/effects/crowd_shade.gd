## CrowdShade — how little light reaches the ground between units and enemies, seen from above.
## PoseModel adds a soft spot to it for everybody it draws. The ground and the models look it up
## in crowd_shade.gdshaderinc: the deeper in a crowd and the lower on a body, the darker. So big
## ones rise out of the swarm, and everybody stands on the ground.
##
## The graphics card adds up the spots, in a picture of the whole map. It is only a look.
class_name CrowdShade
extends SubViewport

## Pixels along each side of the map.
const PIXELS: int = 1024
## How far a spot reaches: so many times the radius of the body, and so much further.
const REACH: float = 1.7
const FURTHER: float = 0.4

const SHADER: Shader = preload("res://scripts/effects/crowd_spot.gdshader")

## The one of this run, and the materials that show it. Those of units outlive a run.
static var _current: CrowdShade = null
static var _followers: Array[ShaderMaterial] = []


func _init() -> void:
	name = "CrowdShade"
	size = Vector2i(PIXELS, PIXELS)
	disable_3d = true
	# Many spots add up to more than 1.
	use_hdr_2d = true
	transparent_bg = true
	render_target_update_mode = SubViewport.UPDATE_ALWAYS


func _enter_tree() -> void:
	_current = self
	for material: ShaderMaterial in _followers:
		show_in(material)


func _exit_tree() -> void:
	_current = null
	for material: ShaderMaterial in _followers:
		show_in(material)


## Have a material that includes crowd_shade.gdshaderinc show the shade of this run and of
## later ones.
static func follow(material: ShaderMaterial) -> void:
	if material not in _followers:
		_followers.append(material)
	show_in(material)


## The same for the material of one run only.
static func show_in(material: ShaderMaterial) -> void:
	# Without a size nothing is darkened.
	material.set_shader_parameter(
		"crowd_shade", null if _current == null else _current.get_texture())
	material.set_shader_parameter(
		"crowd_shade_size", 0.0 if _current == null else float(BuildGrid.GRID_SIZE))


## The spots of one type, for a PoseModel to fill. They are placed in pixels.
func add_spots(height: float) -> MultiMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	var spots := MultiMesh.new()
	spots.transform_format = MultiMesh.TRANSFORM_2D
	spots.mesh = quad
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("height", height)
	var node := MultiMeshInstance2D.new()
	node.multimesh = spots
	node.material = material
	add_child(node)
	return spots
