## Explosion — what one that throws things looks like: a flash, a fireball that turns into
## smoke, a ring of dust, clods of earth, and a scorched spot that fades. HordeManager.exploded
## says when. Shaders move all of it by one number, its age, so that many cost little.
class_name Explosion
extends Node3D

## Seconds that the fire and smoke, the light and the scorched spot last.
const SMOKES: float = 1.9
const LIGHTS: float = 0.45
const SCORCHED: float = 14.0
## No more are shown at once, and no more of them light up what is around them.
const MOST: int = 40
const MOST_LIGHTS: int = 6

const PUFFS: int = 40
const CLODS: int = 34
## Kinds of puff, as explosion_puff.gdshader knows them.
const FIRE: float = 0.0
const SMOKE: float = 1.0
const DUST: float = 2.0

static var _shown: int = 0
static var _lit: int = 0
## Shared by all. They only differ in their materials.
static var _puffs: MultiMesh = null
static var _clods: MultiMesh = null
static var _spot: PlaneMesh = null

var _radius: float = 1.0
var _color: Color = Color.WHITE
var _age: float = 0.0
var _materials: Array[ShaderMaterial] = []
var _cloud: Array[Node3D] = []
var _light: OmniLight3D = null


## radius is how far it throws things.
static func fire(parent: Node3D, at: Vector3, radius: float, color: Color) -> void:
	if _shown >= MOST:
		BurstRing.fire(parent, at, radius, color)
		return
	var explosion := Explosion.new()
	explosion._radius = radius
	explosion._color = color
	explosion.position = Vector3(at.x, 0.0, at.z)
	explosion.process_mode = Node.PROCESS_MODE_PAUSABLE
	parent.add_child(explosion)


func _enter_tree() -> void:
	_shown += 1


func _exit_tree() -> void:
	_shown -= 1
	_put_out()


func _ready() -> void:
	if _puffs == null:
		_make_shapes()
	var spot := MeshInstance3D.new()
	spot.mesh = _spot
	spot.scale = Vector3(_radius, 1.0, _radius) * 1.5
	_add(spot, preload("res://scripts/effects/explosion_ground.gdshader"))
	for shape: MultiMesh in [_clods, _puffs]:
		var node := MultiMeshInstance3D.new()
		node.multimesh = shape
		node.rotation.y = randf() * TAU
		_add(node, preload("res://scripts/effects/explosion_clod.gdshader") if shape == _clods
			else preload("res://scripts/effects/explosion_puff.gdshader"))
		_cloud.append(node)
	if _lit < MOST_LIGHTS:
		_lit += 1
		_light = OmniLight3D.new()
		_light.position.y = Terrain.height_at(position) + _radius * 0.45
		_light.light_color = _color.lerp(Color(1.0, 0.6, 0.25), 0.6)
		_light.omni_range = _radius * 3.0
		add_child(_light)
	_show_age()


func _process(delta: float) -> void:
	_age += delta
	if _age >= SCORCHED:
		queue_free()
		return
	if _age >= SMOKES and not _cloud.is_empty():
		for node: Node3D in _cloud:
			node.queue_free()
		_cloud.clear()
	_show_age()


func _show_age() -> void:
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter("age", _age)
	if _light != null:
		_light.light_energy = 9.0 * pow(maxf(1.0 - _age / LIGHTS, 0.0), 2.0)
		if _age >= LIGHTS:
			_put_out()


func _put_out() -> void:
	if _light != null:
		_lit -= 1
		_light.queue_free()
		_light = null


func _add(node: GeometryInstance3D, shader: Shader) -> void:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("radius", _radius)
	material.set_shader_parameter("tint", _color)
	material.set_shader_parameter("variation", randf())
	material.set_shader_parameter("smokes", SMOKES)
	material.set_shader_parameter("scorched", SCORCHED)
	node.material_override = Terrain.drape(material)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var reach := _radius * 3.0
	node.custom_aabb = AABB(Vector3(-reach, -5.0, -reach), Vector3(reach * 2.0, 40.0, reach * 2.0))
	_materials.append(material)
	add_child(node)


static func _make_shapes() -> void:
	_spot = PlaneMesh.new()
	_spot.size = Vector2(2.0, 2.0)
	_spot.subdivide_width = 23
	_spot.subdivide_depth = 23
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	_puffs = _scatter(quad, PUFFS)
	var clod := SphereMesh.new()
	clod.radius = 0.5
	clod.height = 0.8
	clod.radial_segments = 5
	clod.rings = 2
	_clods = _scatter(clod, CLODS)
	var chance := RandomNumberGenerator.new()
	chance.seed = 7
	for i: int in range(PUFFS):
		# Dust and smoke first, because what comes later is drawn in front.
		var kind := DUST if i < 14 else SMOKE if i < 26 else FIRE
		var turn := (i + chance.randf()) * 2.4
		var out := chance.randf_range(0.8, 1.0) if kind == DUST else sqrt(chance.randf())
		var up := 0.06 if kind == DUST else chance.randf_range(0.3, 1.0)
		_puffs.set_instance_color(i, Color(cos(turn) * out, up, sin(turn) * out, chance.randf()))
		_puffs.set_instance_custom_data(i, Color(
			kind, chance.randf(), chance.randf_range(0.7, 1.2), 0.0))
	for i: int in range(CLODS):
		var turn := (i + chance.randf()) * 2.4
		var out := chance.randf_range(0.25, 1.0)
		_clods.set_instance_color(i, Color(
			cos(turn) * out, chance.randf_range(0.5, 1.0), sin(turn) * out, chance.randf()))
		_clods.set_instance_custom_data(i, Color(
			chance.randf_range(0.05, 0.2), chance.randf(), chance.randf(), 0.0))


static func _scatter(mesh: Mesh, count: int) -> MultiMesh:
	var result := MultiMesh.new()
	result.transform_format = MultiMesh.TRANSFORM_3D
	result.use_colors = true
	result.use_custom_data = true
	result.mesh = mesh
	result.instance_count = count
	for i: int in range(count):
		result.set_instance_transform(i, Transform3D.IDENTITY)
	return result
