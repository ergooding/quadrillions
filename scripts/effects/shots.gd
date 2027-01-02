## Shots — draws everything that is shot: flashes, tracers, smoke and hits, and the shells of
## what flies in a high arc, which it also lands. Created by main.gd and added as a scene child
## (NOT an autoload). Weapon and HordeManager tell it what is fired. How a shot looks is in
## its ShotLook.
##
## Flashes, sparks and smoke are bits in one MultiMesh that shot_bit.gdshader moves by itself, from when
## each was made. So a bit costs one line here and nothing afterwards, and the oldest gives
## its place to the next.
class_name Shots
extends Node3D

## Bits that can be there at once.
const MOST_BITS: int = 4000
## The same for what stays for seconds. It has room of its own, so that a large fight doesn't push it out.
const MOST_LASTING: int = 1500
const MOST_SHELLS: int = 64
const LIGHTS: int = 8
const LIGHT_TIME: float = 0.11
## Seconds between two clouds of smoke behind a shell.
const TRAIL_INTERVAL: float = 0.022
## How high above the ground things are hit.
const HIT_HEIGHT: float = 0.35
## The same for a building that locals shoot at, so that one sees where on it they do.
const WALL_HEIGHT: float = 0.9
## Seconds. See _beam.
const BEAM_AGE: float = 200.0
## A bolt of lightning: seconds that it shows, how thick it is, how far it and its branches stray to
## each side, and how many can start in one tick.
const BOLT_TIME: float = 0.34
const BOLT_WIDTH: float = 0.075
const BOLT_STRAYS: float = 0.8
const MOST_BOLTS: int = 40
## Seconds until ice or a cloud can come again in the same cell, so that many shots don't hide the fight.
const LEFT_AGAIN: float = 0.5
## Seconds until a common blow can show again in the same quarter of a cell, and how many of them
## can in one tick, so that a crowd at a wall doesn't turn into one bright line.
const BLOW_AGAIN: float = 0.15
const MOST_BLOWS: int = 5
## How far such a blow is drawn towards the camera from where it lands.
const TO_CAMERA: float = 0.45
const GLINT := Color(1.0, 0.85, 0.5)
const EARTH := Color(0.075, 0.055, 0.04)
const SMOKE := Color(0.20, 0.19, 0.18)

## As shot_bit.gdshader knows them.
enum Bit { STREAK, FLASH, SMOKE, CHUNK, BOLT, SNOW, ICICLE, CLOUD }


## One that flies in a high arc.
class Shell:
	var from: Vector3
	var to: Vector3   # flat
	var enemy: HordeUnit = null
	## How far beside its target it comes down.
	var beside: Vector3
	var ability: AttackAbility = null
	var damage: float = 0.0
	## Of whoever shot it, or null.
	var count: KillCount = null
	## The type of the native that sent it, if one did.
	var by: EntityData = null
	var by_id: int = 0
	## A native shot it. It lands where it was aimed at, so whoever walks on gets away.
	var is_of_natives: bool = false
	var age: float = 0.0
	var trail_left: float = 0.0
	var at: Vector3
	var before: Vector3


## Set by main.gd. Whoever a shell hits is hurt through it.
var horde_manager: HordeManager = null

## Hears what is shot, or null. Set by main.gd.
var sounds: BattleSound = null

## The look of whatever has none of its own.
var _plain := ShotLook.new()
var _bits: MultiMesh = null
var _next: int = 0
var _lasting: MultiMesh = null
var _next_lasting: int = 0
var _left_at: Dictionary = {}   # cell -> when an element last left something there
var _material: ShaderMaterial = null
var _clock: float = 0.0
var _shells: Array[Shell] = []
var _shell_mesh: MultiMesh = null
var _lights: Array[OmniLight3D] = []
## How bright each was, and seconds that it has left.
var _brightness: PackedFloat32Array = PackedFloat32Array()
var _light_left: PackedFloat32Array = PackedFloat32Array()
var _next_light: int = 0
var _bolts_now: int = 0
var _blows_now: int = 0
var _blow_at: Dictionary = {}   # quarter of a cell -> when a common blow last showed there


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	_material = ShaderMaterial.new()
	_material.shader = preload("res://scripts/effects/shot_bit.gdshader")
	_lasting = _add_mesh(quad, _material, MOST_LASTING)
	_bits = _add_mesh(quad, _material, MOST_BITS)
	# Until they are used they have no size.
	for bits: MultiMesh in [_bits, _lasting]:
		for i: int in range(bits.instance_count):
			bits.set_instance_transform(i, Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO))

	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 3.2
	ball.radial_segments = 8
	ball.rings = 4
	var glowing := StandardMaterial3D.new()
	glowing.vertex_color_use_as_albedo = true
	glowing.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shell_mesh = _add_mesh(ball, glowing, MOST_SHELLS)
	_shell_mesh.visible_instance_count = 0

	for i: int in range(LIGHTS):
		var light := OmniLight3D.new()
		light.visible = false
		add_child(light)
		_lights.append(light)
	_brightness.resize(LIGHTS)
	_light_left.resize(LIGHTS)


func _add_mesh(mesh: Mesh, material: Material, count: int) -> MultiMesh:
	var result := MultiMesh.new()
	result.transform_format = MultiMesh.TRANSFORM_3D
	result.use_colors = true
	result.use_custom_data = true
	result.mesh = mesh
	result.instance_count = count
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
	_material.set_shader_parameter("now", _clock)
	for i: int in range(LIGHTS):
		if _light_left[i] > 0.0:
			_light_left[i] -= delta
			_lights[i].light_energy = _brightness[i] * maxf(_light_left[i] / LIGHT_TIME, 0.0)
			_lights[i].visible = _light_left[i] > 0.0
	_draw_shells(delta)


## Shells land in step with the rest of the fight.
func _physics_process(delta: float) -> void:
	_bolts_now = 0
	_blows_now = 0
	for shell: Shell in _shells:
		shell.age += delta
		if shell.enemy != null:
			if shell.enemy.state == HordeUnit.State.DEAD:
				shell.enemy = null   # it goes on to where that was
			else:
				shell.to = shell.enemy.drawn_position() + shell.beside
	var landed := _shells.filter(func(shell: Shell) -> bool: return shell.age >= shell.ability.air_time)
	if landed.is_empty():
		return
	_shells = _shells.filter(func(shell: Shell) -> bool: return shell.age < shell.ability.air_time)
	for shell: Shell in landed:
		if shell.is_of_natives:
			horde_manager.attacker = shell.by
			horde_manager.attacker_id = shell.by_id
			horde_manager.hit_player(shell.to, shell.damage, shell.ability)
		else:
			# Only whoever it comes down on is hit by all of it.
			if shell.enemy != null and shell.beside.length() > shell.enemy.data.radius:
				shell.enemy = null
			horde_manager.strike(
				shell.enemy, shell.to, shell.damage, shell.ability, shell.to - shell.from,
				shell.count)
		_imbued(shell.from, Terrain.lift(shell.to) + Vector3.UP * HIT_HEIGHT, shell.ability, 0.0)
		if shell.ability.push == null:
			if sounds != null:
				sounds.landed(shell.to)
			if shell.ability.impact != null:
				strike(
					Terrain.lift(shell.to) + Vector3.UP * HIT_HEIGHT, Vector3.DOWN,
					shell.ability.impact, null)
			_hit(
				Terrain.lift(shell.to) + Vector3.UP * HIT_HEIGHT, Vector3.DOWN,
				_look_of(shell.ability), shell.ability.shot_color, 0.0)


func _look_of(attack: AttackAbility) -> ShotLook:
	return attack.look if attack.look != null else _plain


# ---------------------------------------------------------------------------
# What is fired
# ---------------------------------------------------------------------------

## Show a shot that hits at once. muzzle is where it comes from, height included, and at the
## spot on flat ground that it hits, so high above it. side is the line that several barrels stand along.
## is_heard is false for one whose sound is part of that of another.
func fire(
		muzzle: Vector3, at: Vector3, attack: AttackAbility, side: Vector3 = Vector3.ZERO,
		height: float = HIT_HEIGHT, is_heard: bool = true) -> void:
	var look := _look_of(attack)
	var color := attack.shot_color
	if sounds != null and is_heard:
		sounds.shot(muzzle, look)
	var hit := Terrain.lift(at) + Vector3.UP * height
	var way := muzzle.direction_to(hit)
	_flash(muzzle, way, look, color)
	var length := muzzle.distance_to(hit)
	if look.is_beam:
		_beam(muzzle, hit, way, attack)
		return
	var time := length / look.speed
	for i: int in range(look.count):
		var from := muzzle
		var to := hit
		if look.count > 1:
			from += side * ((i + 0.5) / look.count - 0.5) * 2.0
			to += _anywhere(look.scatter) * Vector3(1.0, 0.0, 1.0)
		if look.apart > 0.0 and i > 0:
			var ahead := look.apart * i
			if ahead < length:
				_add(Bit.STREAK, from + way * ahead, from.direction_to(to) * look.speed, look.width,
					look.length, 0.0, 0.0, (length - ahead) / look.speed, color)
			continue
		# The arc: up as fast as gravity takes back until it arrives.
		var gravity := 8.0 * look.arc * length / (time * time)
		var velocity := (to - from) / time + Vector3.UP * gravity * time * 0.5
		if look.is_dull:
			_add(Bit.CHUNK, from, velocity, look.width, look.length, gravity, 0.0, time, color)
		else:
			_add(Bit.STREAK, from, velocity, look.width, look.length, gravity, 0.0, time, color)
			if look.arc == 0.0:
				# A trace of hot air that stays for a moment.
				_add(Bit.SMOKE, from.lerp(to, randf_range(0.15, 0.5)), velocity * 0.01, 0.05, 0.2, 0.0,
					0.0, 0.3, SMOKE)
		if i < 4:
			_hit(to, way, look, color, time)
	_imbued(muzzle, hit, attack, time)
	if attack.ignites > 0.0:
		_ignite(hit, attack, time)


## The same for one whose barrels go off one after the other, gap seconds apart. See ShotLook.in_turn.
## What it does is done at once, with the first of them.
func fire_in_turn(
		muzzles: PackedVector3Array, gap: float, at: Vector3, attack: AttackAbility,
		is_heard: bool = true) -> void:
	var look := _look_of(attack)
	if sounds != null and is_heard:
		sounds.shot(muzzles[0], look)
	var hit := Terrain.lift(at) + Vector3.UP * HIT_HEIGHT
	for barrel: int in range(muzzles.size()):
		var muzzle := muzzles[barrel]
		var way := muzzle.direction_to(hit)
		var after := gap * barrel
		_flash(muzzle, way, look, attack.shot_color, after)
		var time := muzzle.distance_to(hit) / look.speed
		for i: int in range(barrel, maxi(look.count, muzzles.size()), muzzles.size()):
			var to := hit + _anywhere(look.scatter) * Vector3(1.0, 0.0, 1.0)
			_add(Bit.STREAK, muzzle, (to - muzzle) / time, look.width, look.length, 0.0, after, time,
				attack.shot_color)
			if i < muzzles.size():
				_hit(to, way, look, attack.shot_color, after + time)
	_imbued(muzzles[0], hit, attack, muzzles[0].distance_to(hit) / look.speed)
	if attack.ignites > 0.0:
		_ignite(hit, attack, muzzles[0].distance_to(hit) / look.speed)


## Flames where a shot sets things on fire.
func _ignite(hit: Vector3, attack: AttackAbility, time: float) -> void:
	for i: int in range(5):
		_add(Bit.FLASH, hit + _anywhere(attack.splash * 0.6), Vector3.UP * randf_range(0.5, 1.5),
			0.7, 0.2, 0.0, time + randf() * 0.1, 0.35, Color(1.0, 0.4, 0.08))


## Whatever fires in salvos begins to load. BuildingLook shows it.
func reload(muzzle: Vector3, attack: AttackAbility) -> void:
	if sounds != null and _look_of(attack).reload != null:
		sounds.reloads(muzzle, _look_of(attack))


## What the elements of a shot show, from the muzzle to where it hits.
func _imbued(muzzle: Vector3, at: Vector3, attack: AttackAbility, after: float) -> void:
	for element: Element in attack.elements:
		if element.arcs:
			bolt(PackedVector3Array([muzzle, at]), element.color)
			_light_up(at + Vector3.UP * 0.4, 1.0, element.color)
		if may_leave(at, LEFT_AGAIN):
			var wide := maxf(attack.splash, 0.45)
			var more := clampf(wide / 0.7, 1.0, 2.5)
			_freeze(at, wide, roundi(element.icicles * more), element.color, after)
			_snow(at, wide, roundi(element.flakes * more), element.color, after)
			if element.cloud > 0.0:
				_cloud(at, maxf(element.cloud, wide), element.cloud_time, element.color, after)


## What an element leaves around a spot on flat ground, without a shot.
func leave(at: Vector3, wide: float, element: Element) -> void:
	if not may_leave(at, LEFT_AGAIN):
		return
	var from := Terrain.lift(at) + Vector3.UP * HIT_HEIGHT
	_freeze(from, wide, element.icicles * 2, element.color, 0.0)
	_snow(from, wide, element.flakes * 2, element.color, 0.0)
	if element.cloud > 0.0:
		_cloud(from, wide, element.cloud_time, element.color, 0.0)


## Whoever stands beside spikes with an element, at a spot on flat ground.
func breathe(at: Vector3, element: Element) -> void:
	var from := Terrain.lift(at) + Vector3.UP * HIT_HEIGHT
	_snow(from, 0.35, ceili(element.flakes * 0.2), element.color, 0.0)
	if element.icicles > 0 and randf() < 0.3:
		_freeze(from, 0.35, 2, element.color, 0.0)
	if randf() < 0.6 and element.cloud > 0.0:
		_add(Bit.CLOUD, from + _anywhere(0.25), Vector3.UP * 0.25, element.cloud * 0.3, element.cloud * 0.6,
			0.0, 0.0, element.cloud_time * 0.6, element.color)


## Whether an element can leave something at a spot, because it is some seconds since the last time.
func may_leave(at: Vector3, again: float) -> bool:
	var cell := BuildGrid.world_to_cell(at)
	if _clock - float(_left_at.get(cell, -INF)) < again:
		return false
	_left_at[cell] = _clock
	return true


## Icicles that shoot out of the ground around a spot, lean outwards, and melt.
func _freeze(at: Vector3, wide: float, count: int, color: Color, after: float) -> void:
	var turn := randf() * TAU
	at.y = 0.0
	for i: int in range(count):
		var out := Vector3.RIGHT.rotated(Vector3.UP, turn + (i + randf_range(-0.3, 0.3)) * TAU / count)
		var part := randf_range(0.35, 0.9)
		var length := randf_range(0.45, 0.95) * (1.25 - 0.5 * part)
		_add(Bit.ICICLE, Terrain.lift(at + out * wide * part), (Vector3.UP + out * 0.42 * part).normalized(),
			length * randf_range(0.13, 0.19), length, 0.0, after + part * 0.08, randf_range(0.9, 1.5), color)


## Flakes that are thrown up and come down slowly.
func _snow(at: Vector3, wide: float, count: int, color: Color, after: float) -> void:
	for i: int in range(count):
		_add(Bit.SNOW, at + _anywhere(wide * 0.6) * Vector3(1.0, 0.3, 1.0),
			_anywhere(1.6) * Vector3(1.0, 0.0, 1.0) + Vector3.UP * randf_range(2.0, 4.5),
			randf_range(0.09, 0.17), 0.06, 0.45, after, randf_range(1.1, 1.9), color.lightened(randf_range(0.25, 0.75)))


## A cloud that hangs above the ground, with drops that bubble up in it.
func _cloud(at: Vector3, wide: float, time: float, color: Color, after: float) -> void:
	for i: int in range(6):
		var out := Vector3.RIGHT.rotated(Vector3.UP, (i + randf()) * TAU / 6.0) * wide * randf_range(0.2, 0.75)
		_add(Bit.CLOUD, at + out * 0.4 + Vector3.UP * randf_range(-0.1, 0.35), out * 2.4 + Vector3.UP * 0.3,
			wide * 0.25, wide * randf_range(0.5, 0.75), -0.03, after + randf() * 0.12,
			time * randf_range(0.7, 1.0), color)
	for i: int in range(3):
		_add(Bit.CHUNK, at + _anywhere(wide * 0.5) * Vector3(1.0, 0.2, 1.0), Vector3.UP * randf_range(0.5, 1.0),
			0.03, 0.08, -0.4, after + randf() * 0.8, randf_range(0.5, 0.9), color.lightened(0.2))


## Lightning from one spot to the next, height included. A single one only sparks.
func bolt(line: PackedVector3Array, color: Color) -> void:
	_bolts_now += 1
	if _bolts_now > MOST_BOLTS:
		return
	for i: int in range(1, line.size()):
		# One after the other, so that one sees it jump.
		_add(Bit.BOLT, line[i - 1], line[i] - line[i - 1], BOLT_WIDTH, BOLT_STRAYS, 0.0,
			(i - 1) * 0.05, BOLT_TIME, color)
	for i: int in range(line.size()):
		_add(Bit.FLASH, line[i], Vector3.ZERO, 0.4, 0.15, 0.0, maxf(i - 1, 0) * 0.05, BOLT_TIME * 0.7, color)


## Show a sweep that is a blast: what it is loaded with flies out over all of its arc, and most of it
## comes down on the way. way is the middle of the arc.
func fan(muzzle: Vector3, way: Vector3, attack: AttackAbility) -> void:
	var look := _look_of(attack)
	if sounds != null:
		sounds.shot(muzzle, look)
	_flash(muzzle, way, look, attack.shot_color)
	for i: int in range(look.count):
		# Evenly over the arc, so that nobody in it seems to have been missed.
		var turn := deg_to_rad(attack.arc) * ((i + randf()) / look.count - 0.5)
		var out := way.rotated(Vector3.UP, turn)
		var length := attack.reach * (1.0 - 0.7 * randf() * randf())
		var spot := Terrain.lift(muzzle * Vector3(1.0, 0.0, 1.0) + out * length) + Vector3.UP * 0.1
		var time := length / look.speed
		var gravity := 8.0 * look.arc * length / (time * time)
		var velocity := (spot - muzzle) / time + Vector3.UP * gravity * time * 0.5
		var color := attack.shot_color if i % 3 != 0 else look.second_color
		_add(Bit.CHUNK if look.is_dull else Bit.STREAK, muzzle, velocity,
			look.width * randf_range(0.6, 1.5), look.length, gravity, 0.0, time, color)
		if i % 3 == 1:
			_hit(spot, out, look, attack.shot_color, time)


## A ray that is there at once and until the next one.
func _beam(muzzle: Vector3, hit: Vector3, way: Vector3, attack: AttackAbility) -> void:
	var look := _look_of(attack)
	var time := attack.interval * 1.15
	# A streak that set out long ago and is so slow that it seems to stand still.
	var velocity := (hit - muzzle) / BEAM_AGE
	_add(Bit.STREAK, muzzle, velocity, look.width, look.length * muzzle.distance_to(hit), 0.0,
		-BEAM_AGE, BEAM_AGE + time, attack.shot_color)
	# And one the other way, because a streak is thin where it starts.
	_add(Bit.STREAK, hit, -velocity, look.width * 0.6, look.length * muzzle.distance_to(hit), 0.0,
		-BEAM_AGE, BEAM_AGE + time, attack.shot_color)
	# What it is on glows and smokes for as long.
	_add(Bit.FLASH, hit, Vector3.ZERO, look.impact * 1.3, look.impact, 0.0, 0.0, time * 1.6, attack.shot_color)
	_add(Bit.SMOKE, hit, Vector3.UP * 2.4, look.impact * 0.3, look.impact * 1.1, -0.6, 0.0, 0.9, SMOKE.darkened(0.5))
	_hit(hit, way, look, attack.shot_color, 0.0)


## A glint where a shield stopped part of a shot.
func glint(at: Vector3, height: float) -> void:
	_add(Bit.FLASH, Terrain.lift(at) + Vector3.UP * height, Vector3.UP * 0.5, 0.35, 0.1, 0.0, 0.0,
		0.12, GLINT)


## Send off a native's shell to a spot.
func launch_at(
		muzzle: Vector3, at: Vector3, damage: float, attack: AttackAbility, by: EntityData) -> void:
	launch(null, muzzle, at, damage, attack)
	_shells.back().is_of_natives = true
	_shells.back().by = by
	_shells.back().by_id = horde_manager.attacker_id


## Send off a shell in a high arc. It lands on the enemy after the air_time of the attack, or
## if that one has died, where it was. Only then does it hurt anybody. beside is how far it misses by.
func launch(
		enemy: HordeUnit, muzzle: Vector3, at: Vector3, damage: float, attack: AttackAbility,
		count: KillCount = null, beside: Vector3 = Vector3.ZERO) -> void:
	var shell := Shell.new()
	shell.from = muzzle
	shell.to = at + beside
	shell.beside = beside
	shell.enemy = enemy
	shell.damage = damage
	shell.count = count
	shell.ability = attack
	shell.at = muzzle
	shell.before = muzzle
	_shells.append(shell)
	if sounds != null:
		sounds.shot(muzzle, _look_of(attack))
	_flash(muzzle, (_way_of(shell, 0.05) - muzzle).normalized(), _look_of(attack), attack.shot_color)


# ---------------------------------------------------------------------------
# What it is made of
# ---------------------------------------------------------------------------

## after is in how many seconds it goes off. Only one that does at once lights up what is around it.
func _flash(muzzle: Vector3, way: Vector3, look: ShotLook, color: Color, after: float = 0.0) -> void:
	if look.flash > 0.0:
		_add(Bit.FLASH, muzzle + way * look.flash * 0.25, way * 2.0, look.flash, look.flash * 0.5,
			0.0, after, 0.13, color)
		# Tongues of fire, longest straight ahead.
		for i: int in range(5):
			var out := (way + _anywhere(0.45)).normalized() if i > 0 else way
			var reach := look.flash * (2.4 if i == 0 else randf_range(1.0, 1.8))
			_add(Bit.STREAK, muzzle, out * reach / 0.05, look.flash * 0.22, reach, 0.0, after,
				randf_range(0.05, 0.08), color)
		if look.light > 0.0 and after == 0.0:
			_light_up(muzzle + way * 0.3, look.light, color)
	for i: int in range(look.smoke):
		_add(Bit.SMOKE, muzzle + way * 0.1, way * randf_range(1.0, 4.0) * look.flash + _anywhere(0.4),
			look.flash * 0.3, look.flash * randf_range(0.8, 1.3), -0.6, after + 0.02, randf_range(0.5, 0.9), SMOKE)


## way is where the shot flew. after is how long it takes to get there.
func _hit(at: Vector3, way: Vector3, look: ShotLook, color: Color, after: float) -> void:
	if look.impact <= 0.0:
		return
	if not look.is_dull:
		_add(Bit.FLASH, at, Vector3.ZERO, look.impact, look.impact * 0.4, 0.0, after, 0.16, color)
	for i: int in range(look.sparks):
		var out := (_anywhere(1.0) - way * Vector3(0.6, 0.0, 0.6) + Vector3.UP * 0.9).normalized()
		if i % 2 == 0 and not look.is_dull:
			_add(Bit.STREAK, at, out * randf_range(4.0, 9.0), 0.035, 0.35, 14.0, after,
				randf_range(0.12, 0.28), color)
		else:
			_add(Bit.CHUNK, at, out * randf_range(2.0, 5.0), 0.07, 0.03, 14.0, after,
				randf_range(0.25, 0.45), color.darkened(0.55) if look.is_dull else EARTH)
	_add(Bit.SMOKE, at, Vector3.UP * 0.6, look.impact * 0.5, look.impact * 1.5, 0.0, after,
		randf_range(0.35, 0.55), SMOKE.lerp(EARTH, 0.4))


func _light_up(at: Vector3, strength: float, color: Color) -> void:
	var light := _lights[_next_light]
	light.position = at
	light.light_color = color
	light.omni_range = 2.5 + strength * 2.5
	_brightness[_next_light] = strength * 3.0
	_light_left[_next_light] = LIGHT_TIME
	light.light_energy = _brightness[_next_light]
	light.visible = true
	_next_light = (_next_light + 1) % LIGHTS


## A puff of smoke and an ember behind something that an explosion threw.
func trail(from: Vector3, size: float) -> void:
	_add(Bit.SMOKE, from, _anywhere(0.3), size * 0.5, size * 1.3, -0.2, 0.0, randf_range(0.35, 0.7),
		Color(0.10, 0.09, 0.085))
	if randf() < 0.4:
		_add(Bit.CHUNK, from, _anywhere(0.8), size * 0.25, size * 0.08, 6.0, 0.0, 0.4, Color(1.0, 0.5, 0.1))


## Sparks that fly out of something broken, height included.
func sparks(from: Vector3, count: int, size: float) -> void:
	for i: int in range(count):
		_add(Bit.STREAK, from, _anywhere(3.0) + Vector3.UP * randf_range(1.0, 4.5), 0.03 * size, 0.35 * size,
			12.0, randf() * 0.06, randf_range(0.2, 0.45), Color(1.0, 0.72, 0.25))


## Steam or smoke that shoots out of a leak, height included.
func leak(from: Vector3, way: Vector3, size: float, color: Color) -> void:
	_add(Bit.SMOKE, from, way * randf_range(2.0, 3.5) + _anywhere(0.4), size * 0.3, size * randf_range(0.9, 1.4),
		-0.4, 0.0, randf_range(0.5, 0.9), color)


## Something bursts open: a cloud of fluid, height included.
func pop(from: Vector3, size: float, color: Color) -> void:
	_add(Bit.FLASH, from, Vector3.ZERO, size * 0.9, size * 0.4, 0.0, 0.0, 0.1, color)
	for i: int in range(4):
		_add(Bit.SMOKE, from + _anywhere(size * 0.2), _anywhere(size * 1.6) + Vector3.UP * size,
			size * 0.35, size * randf_range(0.7, 1.1), 0.0, 0.0, randf_range(0.35, 0.6), color.darkened(0.25))


## Flames and smoke on somebody who burns.
func burn(from: Vector3, size: float) -> void:
	_add(Bit.FLASH, from, Vector3.UP * randf_range(0.8, 1.8), size * 1.4, size * 0.4, 0.0, 0.0, 0.3,
		Color(1.0, 0.42, 0.08))
	_add(Bit.SMOKE, from + Vector3.UP * size, Vector3.UP * 1.5, size * 0.6, size * 1.6, -0.4, 0.1,
		randf_range(0.6, 1.0), Color(0.07, 0.06, 0.06))


## Dark smoke that rises from somebody who burns and walks on, with a spark in it.
func smolder(from: Vector3, size: float) -> void:
	_add(Bit.SMOKE, from, Vector3(randf_range(-0.2, 0.2), randf_range(1.0, 1.7), randf_range(-0.2, 0.2)),
		size * 0.6, size * 1.7, -0.3, 0.0, randf_range(0.6, 1.1), Color(0.07, 0.06, 0.06))
	_add(Bit.CHUNK, from, _anywhere(0.7) + Vector3.UP * randf_range(1.2, 2.4), size * 0.16, size * 0.05,
		-0.5, 0.0, randf_range(0.4, 0.8), Color(1.0, 0.6, 0.15))


## Whether a common blow at a spot shows: only where the camera looks, and not too many at once.
func _shows_blow(at: Vector3) -> bool:
	if _blows_now >= MOST_BLOWS:
		return false
	var spot := Vector2i(floori(at.x * 2.0), floori(at.z * 2.0))
	if _clock - float(_blow_at.get(spot, -INF)) < BLOW_AGAIN:
		return false
	var camera := get_viewport().get_camera_3d()
	if camera == null or not camera.is_position_in_frustum(at):
		return false
	_blows_now += 1
	_blow_at[spot] = _clock
	return true


## A blow lands, height included: a flash with rays, and what comes off the material that was hit.
## way is where the blow goes, what is null for the ground, and size is how large it is drawn.
func strike(at: Vector3, way: Vector3, look: ImpactLook, what: Substance, size: float = 1.0) -> void:
	if look.is_common and not _shows_blow(at):
		return
	var back := (Vector3.UP * 0.35 - way).normalized()
	at += back * 0.12   # in front of what it hit
	if look.is_common:
		# Bodies in a crowd stand so close that they would hide it.
		at += at.direction_to(get_viewport().get_camera_3d().global_position) * TO_CAMERA
	var color := EARTH.lightened(0.12) if what == null else what.chips
	var glow := GLINT if what == null or what.sparks else color.lightened(0.35)
	var flash := look.flash * size
	_add(Bit.FLASH, at, Vector3.ZERO, flash, flash * 0.55, 0.0, 0.0, 0.2, glow)
	var side := way.cross(Vector3.UP).normalized() if absf(way.y) < 0.9 else Vector3.RIGHT
	var up := side.cross(way).normalized()
	if look.cut > 0.0:
		# Down across it from one side or the other, in front of everything that flies off.
		var along := (side * (1.0 if randf() < 0.5 else -1.0) - up * randf_range(0.3, 0.9)).normalized()
		var long := look.cut * size
		_add(Bit.STREAK, at + back * 0.1 - along * long * 0.6, along * long / 0.17, long * 0.09, long, 0.0, -0.04,
			0.2, glow.lightened(0.5))
	if look.stab > 0.0:
		var long := look.stab * size
		_add(Bit.STREAK, at - way * long, way * long / 0.13, long * 0.08, long, 0.0, -0.03, 0.15, glow.lightened(0.5))
	for i: int in range(look.rays):
		var turn := (i + randf_range(-0.25, 0.25)) * TAU / look.rays
		var out := (side * cos(turn) + up * sin(turn) + back * 0.4).normalized()
		var length := flash * randf_range(0.7, 1.2)
		_add(Bit.STREAK, at, out * length / 0.09, flash * 0.09, length * 0.8, 0.0, 0.0,
			randf_range(0.10, 0.16), glow)
	for i: int in range(look.pieces):
		var out := (back + _anywhere(1.0) * look.spread + Vector3.UP * 0.35 * look.spread).normalized()
		var speed := look.speed * randf_range(0.4, 1.0)
		var after := randf() * look.lasts
		if i % 3 != 0 and (what != null and what.sparks):
			_add(Bit.STREAK, at, out * speed, 0.05, 0.45, 14.0, after, randf_range(0.25, 0.5), GLINT)
		else:
			_add(Bit.CHUNK, at, out * speed * 0.6, randf_range(0.07, 0.16), 0.05, 13.0, after,
				randf_range(0.4, 0.75), color.lerp(color.darkened(0.5), randf()))
	for i: int in range(look.dust):
		_add(Bit.SMOKE, at + side * randf_range(-0.5, 0.5) * flash, _anywhere(1.4) + back * 1.5,
			flash * 0.15, flash * randf_range(0.3, 0.5), 0.0, randf() * look.lasts,
			randf_range(0.5, 0.9), EARTH.lightened(0.22))


## A ring of dust around where something heavy came down, at a spot on flat ground.
func dust(at: Vector3, size: float) -> void:
	for i: int in range(18):
		var out := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 18.0 + randf() * 0.2)
		_add(Bit.SMOKE, Terrain.lift(at) + out * size * 0.4 + Vector3.UP * 0.15,
			out * size * randf_range(2.5, 4.5) + Vector3.UP * 0.6, size * 0.2,
			size * randf_range(0.4, 0.65), 0.0, 0.0, randf_range(0.6, 1.0), EARTH.lightened(0.18))


func _anywhere(reach: float) -> Vector3:
	return Vector3(randf_range(-reach, reach), randf_range(-reach, reach), randf_range(-reach, reach))


## after is in how many seconds it shows up, and life how long it stays. For a streak the sizes
## are its width and length, and for everything else how large it is at first and in the end.
## A bolt has the way to its end instead of a velocity, and how thick it is and how far it strays.
## An icicle has the way it points, its width and its length.
func _add(
		kind: Bit, at: Vector3, velocity: Vector3, size: float, end_size: float, gravity: float,
		after: float, life: float, color: Color) -> void:
	var bits := _bits
	var i := _next
	if kind >= Bit.SNOW:
		bits = _lasting
		i = _next_lasting
		_next_lasting = (i + 1) % MOST_LASTING
	else:
		_next = (i + 1) % MOST_BITS
	bits.set_instance_transform(i, Transform3D(Basis(
		velocity, Vector3(size, end_size, gravity), Vector3(_clock + after, life, kind)
	), at))
	bits.set_instance_color(i, color)
	bits.set_instance_custom_data(i, Color(randf(), 0.0, 0.0, 0.0))


# ---------------------------------------------------------------------------
# Shells
# ---------------------------------------------------------------------------

## Where a shell is at a part of its way, from 0 to 1.
func _way_of(shell: Shell, part: float) -> Vector3:
	var to := Terrain.lift(shell.to) + Vector3.UP * HIT_HEIGHT
	var top := shell.from.distance_to(to) * _look_of(shell.ability).arc
	return shell.from.lerp(to, part) + Vector3.UP * top * 4.0 * part * (1.0 - part)


func _draw_shells(delta: float) -> void:
	var shown := mini(_shells.size(), MOST_SHELLS)
	_shell_mesh.visible_instance_count = shown
	for i: int in range(shown):
		var shell := _shells[i]
		var look := _look_of(shell.ability)
		shell.before = shell.at
		shell.at = _way_of(shell, minf(shell.age / shell.ability.air_time, 1.0))
		var along := shell.at - shell.before
		if along.length_squared() > 0.0001:
			var ahead := along.normalized()
			var side := ahead.cross(Vector3.UP if absf(ahead.y) < 0.99 else Vector3.RIGHT).normalized()
			_shell_mesh.set_instance_transform(i, Transform3D(
				Basis(side * look.width, ahead * look.width, side.cross(ahead) * look.width), shell.at))
		var color := shell.ability.shot_color
		_shell_mesh.set_instance_color(i, color if look.is_dull else color.lerp(Color.WHITE, 0.4))
		shell.trail_left -= delta
		if shell.trail_left <= 0.0:
			shell.trail_left = TRAIL_INTERVAL
			_add(Bit.SMOKE, shell.at, _anywhere(0.15), look.width * 1.0, look.width * 2.6, 0.0, 0.0,
				0.5, color.darkened(0.6) if look.is_dull else SMOKE)
			if not look.is_dull:
				_add(Bit.FLASH, shell.at, Vector3.ZERO, look.width * 2.4, look.width, 0.0, 0.0, 0.1, color)
