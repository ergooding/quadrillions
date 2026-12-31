## Wading — shows how the player's units stir up shallow water: rings that spread from every step and
## add up to a wake, drops that fly up, and a larger splash from whoever comes in. UnitManager tells it
## about everybody it draws in water. It is only a look, made by main.gd as a child (NOT an autoload).
##
## Like Splats, rings and drops are one MultiMesh each that a shader moves by the age of each one. So
## one costs a line here and nothing afterwards, and the oldest gives its place to the next.
class_name Wading
extends Node3D

const MOST_RINGS: int = 1500
const MOST_DROPS: int = 2000
## Water less deep than this only wets the bank.
const LEAST_DEPTH: float = 0.5
## A new ring comes after so far, in units and per unit of the body's radius.
const STEP: float = 0.45
const STEP_BY_SIZE: float = 0.6
## The same for one who stands still, in seconds.
const RESTS: float = 1.3
## Seconds that a ring spreads for, and how wide it gets.
const RING_LIFE: float = 1.25
const REACH: float = 0.35
const REACH_BY_SIZE: float = 2.0
## Drops per step, and per unit of the body's radius, and how fast they fly up.
const DROPS: float = 3.0
const DROPS_BY_SIZE: float = 9.0
const DROP_SPEED: float = 2.1
const DROP_GRAVITY: float = 9.0
## How many times as much one stirs up on its way in.
const SPLASH: float = 3.0
## One who wasn't in water for so many seconds comes in anew.
const LEFT_AFTER: float = 0.5
const FOAM := Color(0.50, 0.62, 0.60)
## The kind of bit that is a drop, for shot_bit.gdshader.
const DROP_BIT: float = 3.0


## Somebody in the water.
class Wader:
	var at: Vector3
	## When it made its last ring, and when it was seen last.
	var ringed: float
	var seen: float
	var is_left: bool = false


var _waders: Dictionary = {}   # PlayerUnit or Squad.Member -> Wader
var _rings: MultiMesh = null
var _drops: MultiMesh = null
var _next_ring: int = 0
var _next_drop: int = 0
var _ring_material := ShaderMaterial.new()
var _drop_material := ShaderMaterial.new()
var _clock: float = 0.0
var _tidy_left: float = LEFT_AFTER


## The distance to the shore for every cell, as the ground has it.
func _init(shore: Texture2D) -> void:
	_ring_material.shader = preload("res://scripts/effects/wading_ring.gdshader")
	_ring_material.set_shader_parameter("shore", shore)
	_ring_material.set_shader_parameter("water_drop", Terrain.WATER_DROP)
	_drop_material.shader = preload("res://scripts/effects/shot_bit.gdshader")


func _ready() -> void:
	Terrain.drape(_ring_material)
	var square := PlaneMesh.new()
	square.size = Vector2(2.0, 2.0)
	_rings = _add_mesh(square, _ring_material, MOST_RINGS)
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	_drops = _add_mesh(quad, _drop_material, MOST_DROPS)


func _add_mesh(mesh: Mesh, material: Material, count: int) -> MultiMesh:
	var result := MultiMesh.new()
	result.transform_format = MultiMesh.TRANSFORM_3D
	result.use_colors = true
	result.use_custom_data = true
	result.mesh = mesh
	result.instance_count = count
	# Until they are used they have no size.
	for i: int in range(count):
		result.set_instance_transform(
			i, Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO))
	var node := MultiMeshInstance3D.new()
	node.multimesh = result
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var side := float(BuildGrid.GRID_SIZE)
	node.custom_aabb = AABB(Vector3(0.0, -5.0, 0.0), Vector3(side, 40.0, side))
	add_child(node)
	return result


func _process(delta: float) -> void:
	_clock += delta
	_ring_material.set_shader_parameter("now", _clock)
	_drop_material.set_shader_parameter("now", _clock)
	_tidy_left -= delta
	if _tidy_left <= 0.0:
		_tidy_left = LEFT_AFTER
		for who: Object in _waders.keys():
			if _clock - (_waders[who] as Wader).seen > LEFT_AFTER:
				_waders.erase(who)


## Somebody is drawn in water that is so deep, at a spot on flat ground.
func wade(who: Object, at: Vector3, depth: float, facing: Vector3, radius: float) -> void:
	if depth < LEAST_DEPTH:
		return
	var wader: Wader = _waders.get(who)
	if wader == null:
		wader = Wader.new()
		wader.at = at
		wader.ringed = _clock
		_waders[who] = wader
		_ring(at, radius, 1.4, 1.0)
		_splash(at, facing, radius, SPLASH)
	wader.seen = _clock
	if wader.at.distance_to(at) >= STEP + radius * STEP_BY_SIZE:
		wader.at = at
		wader.ringed = _clock
		wader.is_left = not wader.is_left
		var side := Vector3(-facing.z, 0.0, facing.x) * radius * (0.5 if wader.is_left else -0.5)
		_ring(at + side, radius, 1.0, 1.0)
		_splash(at + side + facing * radius * 0.6, facing, radius, 1.0)
	elif _clock - wader.ringed >= RESTS:
		wader.ringed = _clock
		_ring(at, radius, 0.8, 0.45)


## strength is how clearly it shows, from 0 to 1.
func _ring(at: Vector3, radius: float, wider: float, strength: float) -> void:
	var reach := (REACH + radius * REACH_BY_SIZE) * wider
	_rings.set_instance_transform(_next_ring, Transform3D(
		Basis(
			Vector3(reach, radius * 0.7, strength),
			Vector3(_clock, RING_LIFE * randf_range(0.85, 1.15), randf()), Vector3.ZERO),
		Vector3(at.x, 0.0, at.z)))
	_rings.set_instance_color(_next_ring, FOAM)
	_next_ring = (_next_ring + 1) % MOST_RINGS


func _splash(at: Vector3, facing: Vector3, radius: float, times: float) -> void:
	var surface := Terrain.lift(Vector3(at.x, 0.0, at.z)) + Vector3.DOWN * Terrain.WATER_DROP
	var size := sqrt(radius)
	for i: int in range(int((DROPS + radius * DROPS_BY_SIZE) * times)):
		var out := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
		var up := DROP_SPEED * (0.55 + size) * randf_range(0.6, 1.2)
		_drops.set_instance_transform(_next_drop, Transform3D(
			Basis(
				(out * 0.7 + facing * 0.5) * (0.4 + size) * randf_range(0.5, 1.2) + Vector3.UP * up,
				Vector3(0.032, 0.02, DROP_GRAVITY) * Vector3(0.7 + size, 0.7 + size, 1.0),
				# Until it is back on the water.
				Vector3(_clock, 2.0 * up / DROP_GRAVITY, DROP_BIT)),
			surface + out * radius * 0.6))
		_drops.set_instance_color(_next_drop, FOAM * randf_range(0.8, 1.15))
		_drops.set_instance_custom_data(_next_drop, Color(randf(), 0.0, 0.0))
		_next_drop = (_next_drop + 1) % MOST_DROPS
