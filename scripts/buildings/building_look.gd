## BuildingLook — what one building looks like: its model, or a stand-in with its icon on the
## roof, and how that goes up, aims and grows. Looks only; nothing here decides anything.
## BuildingPlacer gives every building one, as the child "Look". BuildingLooks and
## BuildingPlacer tell it what happens. Portrait uses one as well.
##
## Parts of a model that do something, by their name:
##   turret, turret_2 ...   turn towards what the building shoots at
##   barrel                 kicks back with every shot, unless its ShotLook has no kick and "fire"
##                          moves it. With barrel_2 and on, they can go off one after the other
##   eye, housing, shutter_1,
##   pupil, gun_1 ...       an eye with guns in its pupil; see EyeLook
##   waist, head, lane_1,
##   arm_1_upper ...        a torso with guns for a head; see TorsoLook
##   lean, torso, round,
##   ring_1 ...             a torso with a barrel for a neck, that swallows its rounds; see GulletLook
##   spin                   looks around: turns, holds still, and turns on
##   post, arm, diagonal,
##   straight               a building that joins up with its neighbors, like a wall
##   <improvement>_<level>  shows once the building has that level of an improvement; more can follow,
##                          as in speed_1_arm
##   trunk, thigh_1, shin_1,
##   foot_1 ...             a building that walks; see WalkerLegs
##   platform, mast_1 ...   an elevator: what moves up and down, and what it moves along, as many
##                          as the cliff is high
##   bridge                 the way from the platform over the cliff
##   screen, roof, legs     only on the stand-ins: the icon, a gun, and legs to walk on
## A model can also have movements of its own, made with `moves` in art/kit.py:
##   train, research        over and over while the building does that
##   batch                  for what its gatherers bring in, BATCH_ROUNDS times each
##   run                    over and over as long as the building stands and does nothing else
##   done                   once, when a unit comes out
##   launch, away, land     once when its rocket leaves, over and over while it is gone, and once
##                          when it comes back
##   fire                   once with every shot, until the next one is loaded
##   dig                    once, when it has landed. On the way down it is held at the beginning
##   grow                   how far it is shows how far the level before has turned into this one
##   grip                   once, when it has become this level
class_name BuildingLook
extends Node3D

const SHADER: Shader = preload("res://scripts/buildings/building.gdshader")
const SKINS: TextureLayered = preload("res://resources/textures/skins.png")
const MADE: TextureLayered = preload("res://resources/textures/made.png")

## The stand-ins, by footprint, and how high each was modeled.
const STAND_INS: Dictionary = {
	Vector2i(1, 1): 1.3, Vector2i(2, 1): 1.3, Vector2i(2, 2): 1.35,
	Vector2i(3, 2): 1.7, Vector2i(3, 3): 1.8,
}
const STAND_IN_PATH: String = "res://resources/models/placeholder_%dx%d.glb"
## The gun put on a stand-in that can attack.
const STAND_IN_GUN: String = "res://resources/models/tower.glb"

## A dark slab under every building, so that its cells show, with a base that reaches into
## the ground for where the ground beside it is lower. In world units.
const SLAB_HEIGHT: float = 0.06
const BASE_DEPTH: float = 2.0
const SEAM: float = 0.06
const SLAB_COLOR := Color(0.11, 0.115, 0.125)

## What still shows of a building that is let into the ground, in world units.
const LOWERED_HEIGHT: float = 0.12

## Room under the body of a building that walks.
const LEG_ROOM: float = 0.4

## Each piece of the mast of an elevator is this high.
const MAST_HEIGHT: float = 2.5

## Pictures a second of the movements that art/kit.py makes.
const MOVES_PER_SECOND: float = 30.0
## A movement goes on by this many seconds at most from one picture to the next.
const LONGEST_STEP: float = 0.15
const TURN_SPEED: float = 14.0      # radians per second
## How many rounds of its work a building does for each batch that comes in.
const BATCH_ROUNDS: int = 2
## What spins turns this far, in radians, and stands still for the rest of these seconds.
const SPIN_STEP: float = 1.9
const SPIN_TIME: float = 1.4
const SPIN_EVERY: float = 5.0
## Without a target for this many seconds, a turret looks around: this far to each side, in this
## many seconds for all of it.
const CALM_AFTER: float = 3.0
const SCAN_REACH: float = 0.7
const SCAN_TIME: float = 7.0
const SCAN_SPEED: float = 1.6
## Seconds until a barrel is back after a shot.
const JOLT_TIME: float = 0.35
const KICK_TIME: float = 0.32

## How long a building still glows after the last work on it, in seconds.
const HEAT_TIME: float = 0.35

## Damage shows in this many steps, and in one of this many patterns.
const HARM_STEPS: int = 12
const HARM_PATTERNS: int = 5
## From here on a building smokes.
const SMOKES_FROM: float = 0.5

static var _finished: Dictionary = {}   # [tint, step of harm, pattern] -> a shared material
static var _slab_material: StandardMaterial3D = null
static var _arms: Dictionary = {}       # [BuildingData that joins up, has spikes] -> its meshes for "arm" and "diagonal"

var data: BuildingData = null
## Which way its front looks, see BuildingData.AHEAD. Only the model is turned, so everything
## else here has the directions of the world.
var facing: int = 0

var _model: Node3D = null
var _turrets: Array[Node3D] = []
var _barrels: Dictionary = {}           # node -> where it rests
var _spinners: Array[Node3D] = []
var _aim := Vector3.ZERO                # direction in the world, or zero
var _kick_left: float = 0.0
## How far a blow has pushed it, in the world, and seconds until it stands still again. See jolt.
var _jolt := Vector3.ZERO
var _jolt_left: float = 0.0
var _shot: ShotLook = null
var _shots_fired: int = 0
## Seconds that the movement "fire" takes for the last shot.
var _shot_time: float = 0.0
## What plays the movements of the model, or null.
var _mover: AnimationPlayer = null
## The movement it repeats now, or "", and how many more rounds it has for what came in.
var _work: String = ""
var _rounds: int = 0
## How fast it does its rounds, so that several of a type don't move as one.
var _pace: float = randf_range(0.88, 1.12)
## Seconds for looking around, and since the last shot.
var _clock: float = randf() * SCAN_TIME
var _calm: float = CALM_AFTER
var _platform: Node3D = null
var _bridge: Node3D = null
var _masts: Array[Node3D] = []
var _joints: Dictionary = {}            # which side -> the part that reaches out there
var _plain: Dictionary = {}             # part of a wall -> its mesh without spikes
var _wall_ends: Node3D = null           # pieces of the wall this is part of

# While it goes up, or turns into its next level.
var _own_materials: Array[ShaderMaterial] = []
var _scaffold: Scaffold = null
var _top: float = 1.0
var _heat: float = 0.0
var _built: float = 1.0
var _next: BuildingLook = null
var _legs: WalkerLegs = null
var _eye: EyeLook = null
var _torso: TorsoLook = null
var _gullet: GulletLook = null
var _harm: int = 0                      # in steps
var _pattern: int = randi() % HARM_PATTERNS
var _smoke: DamageSmoke = null


static func create(p_data: BuildingData, p_facing: int = 0) -> BuildingLook:
	var result := BuildingLook.new()
	result.name = "Look"
	result.data = p_data
	result.facing = p_facing if p_data.has_front() else 0
	result._build()
	return result


## The look of a building that is there.
static func of(building: Node3D) -> BuildingLook:
	return building.get_node("Look") as BuildingLook


# ---------------------------------------------------------------------------
# Making it
# ---------------------------------------------------------------------------

func _build() -> void:
	add_child(_make_slab())
	if data.model != null:
		_model = data.model.instantiate()
		add_child(_model)
		if joins_up():
			for part: String in ["post", "arm", "diagonal", "straight"]:
				_plain[part] = (_model.get_node(part) as MeshInstance3D).mesh
			show_spikes()
	else:
		_build_stand_in()
	_model.rotation.y += BuildingData.angle_of(facing)
	_legs = WalkerLegs.of(_model)
	_eye = EyeLook.of(_model)
	_torso = TorsoLook.of(_model)
	_gullet = GulletLook.of(_model)
	_mover = _model.get_node_or_null("AnimationPlayer")
	if _mover != null:
		# _process moves it on, so that it stops with the game.
		_mover.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for part: Node3D in _parts(_model):
		if part.name.begins_with("turret"):
			if _torso == null:
				_turrets.append(part)
		elif part.name.begins_with("barrel"):
			_barrels[part] = part.position
		elif part.name.begins_with("spin"):
			_spinners.append(part)
		elif part.name.begins_with("mast"):
			_masts.append(part)
	_platform = _model.get_node_or_null("platform")
	_bridge = _model.get_node_or_null("bridge")
	show_platform(Vector3.ZERO, 0.0)
	var attack := AttackAbility.of(data)
	_shot = attack.look if attack != null and attack.look != null else ShotLook.new()
	_paint(_material())
	_top = _height_of(_model)
	show_levels({})
	join_up(0)
	_rest()


## Show the platform of an elevator at a height, and as much of the rest as it takes to get to
## a place on top of the cliff. top is seen from the middle of the building; zero is nowhere.
func show_platform(top: Vector3, height: float) -> void:
	while not _masts.is_empty() and top.y > MAST_HEIGHT * _masts.size() + 0.5:
		var piece := _masts[-1].duplicate() as Node3D
		piece.name = "mast_%d" % (_masts.size() + 1)
		piece.position.y += MAST_HEIGHT
		_model.add_child(piece)
		_masts.append(piece)
	for i: int in range(_masts.size()):
		_masts[i].visible = i == 0 or top.y > MAST_HEIGHT * i + 0.5
	if _platform != null:
		_platform.position.y = height
	if _bridge != null:
		_bridge.visible = top != Vector3.ZERO
		if _bridge.visible:
			var way := (
				Vector3(signf(top.x), 0.0, 0.0) if absf(top.x) > absf(top.z)
				else Vector3(0.0, 0.0, signf(top.z)))
			var edge := data.footprint.x * 0.5
			# The bridge belongs to the model, which may be turned.
			var turn := _model.rotation.y
			_bridge.position = (way * edge).rotated(Vector3.UP, -turn) + Vector3.UP * top.y
			_bridge.rotation.y = atan2(way.x, way.z) - turn
			_bridge.scale.z = maxf(maxf(absf(top.x), absf(top.z)) - edge - 0.5, 1.0)


func _build_stand_in() -> void:
	var size := data.footprint
	var turned := size.y > size.x
	var wanted := Vector2i(size.y, size.x) if turned else size
	var nearest := Vector2i(1, 1)
	for made: Vector2i in STAND_INS:
		if (made - wanted).length_squared() < (nearest - wanted).length_squared():
			nearest = made
	_model = (load(STAND_IN_PATH % [nearest.x, nearest.y]) as PackedScene).instantiate()
	add_child(_model)
	var walks := MoveAbility.of(data) != null
	var room := LEG_ROOM if walks else 0.0
	var stretch := Vector3(
		float(wanted.x) / nearest.x, (data.height - room) / STAND_INS[nearest],
		float(wanted.y) / nearest.y
	)
	if turned:
		_model.rotation.y = PI * 0.5
	for part: Node3D in _model.get_children():
		if part.name != "legs":
			part.scale = stretch
			part.position = part.position * stretch + Vector3(0.0, room, 0.0)
	_model.get_node("legs").visible = walks
	var screen := _model.get_node("screen") as MeshInstance3D
	if AttackAbility.of(data) != null:
		screen.visible = false
		var gun := (load(STAND_IN_GUN) as PackedScene).instantiate()
		var turret := gun.get_node("waist/turret") as Node3D
		turret.get_parent().remove_child(turret)
		_disown(turret)
		gun.queue_free()
		turret.position = (_model.get_node("roof") as Node3D).position
		turret.scale = Vector3.ONE * minf(wanted.x, wanted.y)
		_model.add_child(turret)
		return
	var sign_ := Sprite3D.new()
	sign_.texture = UiArt.icon(data.id if data.icon == "" else data.icon, data.color)
	sign_.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sign_.axis = Vector3.AXIS_Y
	sign_.pixel_size = screen.get_aabb().size.z * 0.86 / sign_.texture.get_height()
	sign_.position = screen.position + Vector3(0.0, 0.04, 0.0)
	sign_.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sign_.name = "sign"
	add_child(sign_)


static func _disown(node: Node) -> void:
	node.owner = null
	for child: Node in node.get_children():
		_disown(child)


func _make_slab() -> MeshInstance3D:
	if _slab_material == null:
		_slab_material = StandardMaterial3D.new()
		_slab_material.albedo_color = SLAB_COLOR
	var box := BoxMesh.new()
	var size := data.turned(facing)
	box.size = Vector3(size.x - SEAM, SLAB_HEIGHT + BASE_DEPTH, size.y - SEAM)
	var slab := MeshInstance3D.new()
	slab.name = "Slab"
	slab.mesh = box
	slab.material_override = _slab_material
	slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	slab.position.y = (SLAB_HEIGHT - BASE_DEPTH) * 0.5
	slab.visible = data.has_slab
	return slab


## The material of models that are finished. All with the same tint and damage share one.
static func finished_material(tint: Color, harm: int = 0, pattern: int = 0) -> ShaderMaterial:
	var key := [tint, harm, pattern if harm > 0 else 0]
	if not _finished.has(key):
		var material := ShaderMaterial.new()
		material.shader = SHADER
		material.set_shader_parameter("tint", tint)
		material.set_shader_parameter("skins", SKINS)
		material.set_shader_parameter("made", MADE)
		CrowdShade.follow(material)
		Fluids.follow(material)
		material.set_shader_parameter("harm", float(harm) / HARM_STEPS)
		material.set_shader_parameter("harm_pattern", float(pattern))
		_finished[key] = material
	return _finished[key]


## The same for everybody of a type that moves by itself. Its flesh doesn't ripple on top of that.
static func moving_material(tint: Color) -> ShaderMaterial:
	if not _finished.has(tint):
		var material: ShaderMaterial = finished_material(tint).duplicate()
		material.set_shader_parameter("ripples", 0.0)
		CrowdShade.follow(material)
		Fluids.follow(material)
		_finished[tint] = material
	return _finished[tint]


func _material() -> ShaderMaterial:
	return finished_material(data.color, _harm, _pattern)


## All the parts below a node, near and far, that have a mesh.
static func _parts(node: Node) -> Array[Node3D]:
	var result: Array[Node3D] = []
	for child: Node in node.get_children():
		if child is MeshInstance3D:
			result.append(child)
		result.append_array(_parts(child))
	return result


func _paint(material: ShaderMaterial) -> void:
	for part: MeshInstance3D in _parts(_model):
		part.material_override = material


## Where the highest part of the model ends that shows from the start.
func _height_of(model: Node3D) -> float:
	var top := 0.1
	for part: MeshInstance3D in _parts(model):
		if _improvement_of(part.name) == "":
			top = maxf(top, (_place_in(part) * part.get_aabb()).end.y)
	return top


## A part's place in the space of this node.
func _place_in(part: Node3D) -> Transform3D:
	var result := part.transform
	var parent := part.get_parent()
	while parent != self:
		if parent is Node3D:
			result = (parent as Node3D).transform * result
		parent = parent.get_parent()
	return result


# ---------------------------------------------------------------------------
# What happens to it
# ---------------------------------------------------------------------------

## Show the parts that come with the levels of its improvements, as ImprovementData -> level.
func show_levels(levels: Dictionary) -> void:
	var reached: Dictionary = {}
	for what: ImprovementData in levels:
		reached[what.id] = levels[what]
	for part: Node3D in _parts(_model):
		var id := _improvement_of(part.name)
		if id != "":
			part.visible = reached.get(id, 0) >= int(String(part.name).get_slice("_", 1))
	if _eye != null:
		_eye.show_level(reached.get("speed", 0), not is_inside_tree())
	if _torso != null:
		_torso.show_level(reached.get("speed", 0), not is_inside_tree())
	if _gullet != null:
		_gullet.show_level(reached.get("range", 0), not is_inside_tree())


func _improvement_of(part: String) -> String:
	for what: ImprovementData in data.improvements:
		if part.begins_with(what.id + "_"):
			return what.id
	# The gun of a stand-in brings the parts of another type.
	return "none" if data.model == null and part.get_slice("_", 1).is_valid_int() and not part.begins_with("turret") else ""


## Show how damaged it is, from 0 for whole to 1.
func show_harm(share: float) -> void:
	var step := clampi(ceili(share * HARM_STEPS - 0.01), 0, HARM_STEPS)
	if step == _harm:
		return
	_harm = step
	if _own_materials.is_empty():
		_paint(_material())
	for material: ShaderMaterial in _own_materials:
		material.set_shader_parameter("harm", float(_harm) / HARM_STEPS)
		material.set_shader_parameter("harm_pattern", float(_pattern))
	if _wall_ends != null:
		for end: MeshInstance3D in _wall_ends.get_children():
			end.material_override = finished_material(end.get_meta("tint"), _harm, _pattern)
	# Walls only break, or a long one would hide the fight in smoke.
	var smoke := (float(_harm) / HARM_STEPS - SMOKES_FROM) / (1.0 - SMOKES_FROM)
	if smoke < 0.0 or joins_up():
		if _smoke != null:
			_smoke.queue_free()
			_smoke = null
		return
	if _smoke == null:
		_smoke = DamageSmoke.new(Vector3(data.turned(facing).x, _top, data.turned(facing).y))
		add_child(_smoke)
	_smoke.show_harm(smoke)


## Let it into the ground, from 0 for not at all to 1.
func show_lowered(share: float) -> void:
	_model.position.y = -maxf(_top - LOWERED_HEIGHT, 0.0) * smoothstep(0.0, 1.0, share)


## True if it is made to join up with its neighbors.
func joins_up() -> bool:
	return data.model != null and _model.has_node("arm")


## Have the spikes that its type has now, or none.
func show_spikes() -> void:
	if _next != null:
		_next.show_spikes()
	var has_spikes := WallSpikes.has(data)
	for part: String in _plain:
		var shown := _model.get_node(part) as MeshInstance3D
		shown.mesh = (
			WallSpikes.on(_plain[part], part, WallSpikes.elements_of(data)) if has_spikes
			else _plain[part])
	for side: int in _joints:
		_joints[side].mesh = (_model.get_node("arm" if side % 2 == 0 else "diagonal") as MeshInstance3D).mesh


## Reach out to its neighbors. The sides have a bit each, counterclockwise from +X: 1 for +X,
## 2 for the corner of +X and -Z, 4 for -Z and so on up to 128.
func join_up(sides: int) -> void:
	if not joins_up():
		return
	var is_straight := sides == 0b00010001 or sides == 0b01000100
	var straight := _model.get_node("straight") as MeshInstance3D
	straight.visible = is_straight
	straight.rotation.y = PI * 0.5 if sides == 0b01000100 else 0.0
	(_model.get_node("post") as Node3D).visible = not is_straight
	(_model.get_node("arm") as Node3D).visible = false
	(_model.get_node("diagonal") as Node3D).visible = false
	for i: int in range(8):
		var shows := not is_straight and (sides & (1 << i)) != 0
		if shows and not _joints.has(i):
			var part := _model.get_node("arm" if i % 2 == 0 else "diagonal") as MeshInstance3D
			var joint := MeshInstance3D.new()
			joint.mesh = part.mesh
			joint.material_override = part.material_override
			joint.rotation.y = i * PI * 0.25
			_model.add_child(joint)
			_joints[i] = joint
		if _joints.has(i):
			_joints[i].visible = shows


## Close the gaps to its neighbors with pieces of the wall that it is part of, for a building
## that doesn't join up by itself. The sides are those of join_up.
func join_wall(wall: BuildingData, sides: int) -> void:
	if _wall_ends != null:
		_wall_ends.queue_free()
		_wall_ends = null
	if sides == 0 or wall.model == null:
		return
	var elements: Array[Element] = []
	if WallSpikes.has(wall):
		elements = WallSpikes.elements_of(wall)
	var kind := [wall, WallSpikes.has(wall), elements]
	if not _arms.has(kind):
		var model := wall.model.instantiate()
		_arms[kind] = ["arm", "diagonal"].map(func(part: String) -> Mesh:
			var mesh := (model.get_node(part) as MeshInstance3D).mesh
			return WallSpikes.on(mesh, part, elements) if kind[1] else mesh)
		model.free()
	_wall_ends = Node3D.new()
	_wall_ends.visible = _own_materials.is_empty()
	for i: int in range(8):
		if (sides & (1 << i)) != 0:
			var end := MeshInstance3D.new()
			end.mesh = _arms[kind][i % 2]
			end.material_override = finished_material(wall.color, _harm, _pattern)
			end.set_meta("tint", wall.color)
			end.rotation.y = i * PI * 0.25
			_wall_ends.add_child(end)
	add_child(_wall_ends)


## Where something that looks around looks, from -1 to 1: it stares to one side, then to the other.
static func _scan(share: float) -> float:
	return 0.0 if share < 0.2 else 1.0 if share < 0.5 else 0.3 if share < 0.6 else -1.0 if share < 0.9 else 0.0


## Turn towards a spot on the ground and fire. It turns at once, so that the shot comes out of
## the barrel. haste is how many times as fast as its attack says it is at the moment.
func shoot_at(target: Vector3, haste: float = 1.0) -> void:
	_aim = target - global_position
	_aim.y = 0.0
	for turret: Node3D in _turrets:
		turret.rotation.y = _turn_of(turret)
	_kick_left = KICK_TIME
	_shots_fired += 1
	_calm = 0.0
	if _eye != null:
		_eye.shoot_at(target)
		# It fires faster than the movement goes, so that one goes on.
		if _mover == null or not _mover.is_playing():
			_play("fire")
		return
	var speed := maxf(1.0, _seconds_of("fire") * haste / Improvements.attack_of(get_parent()).interval)
	_shot_time = _seconds_of("fire") / speed
	if _torso != null:
		_torso.shoot_at(target, barrel_gap(), _shot_time, _shot.rock)
	if _gullet != null:
		_gullet.shoot_at(target)
	_play("fire", speed)
	if _next != null:
		_next._aim = _aim


## It has fired all of its rounds, and loads for so many seconds.
func reload(seconds: float) -> void:
	if _eye != null:
		_eye.blink(seconds)


## What it is busy with: "train", "research", "run", "away" or "" for nothing. It always finishes a round it began.
func show_work(motion: String) -> void:
	if motion == _work:
		return
	_work = motion
	_go_on()


## Its gatherers brought something in.
func show_batch() -> void:
	_rounds = BATCH_ROUNDS
	_go_on()


## Begin the next round, if there is something to do and it isn't in the middle of one.
func _go_on() -> void:
	if _mover == null or _mover.is_playing():
		return
	if _work != "" and _mover.has_animation(_work):
		_play(_work, _pace)
	elif _rounds > 0:
		_rounds -= 1
		_play("batch")


func has_motion(motion: String) -> bool:
	return _mover != null and _mover.has_animation(motion)


## Something happened that has a movement of its own, such as "done", "launch" or "land".
func show_once(motion: String) -> void:
	_play(motion)


func _play(motion: String, speed: float = 1.0) -> void:
	if not has_motion(motion):
		return
	_mover.stop()
	_mover.play(motion, -1.0, speed)
	set_process(true)


## Stand still in a movement, this far through it. The first picture of a movement is how the
## model rests, so it begins with the second.
func hold(motion: String, share: float) -> void:
	if not has_motion(motion):
		return
	_mover.play(motion)
	_mover.seek(lerpf(1.0 / MOVES_PER_SECOND, _seconds_of(motion), share), true)
	_mover.pause()


## It has just come down, and its roots strike.
func dig_in() -> void:
	if not has_motion("dig"):
		return
	hold("dig", 0.0)
	_mover.play()
	set_process(true)


func _seconds_of(motion: String) -> float:
	return _mover.get_animation(motion).length if _mover != null and _mover.has_animation(motion) else 0.0


func _turn_of(turret: Node3D) -> float:
	return atan2(_aim.x, _aim.z) - (turret.get_parent() as Node3D).global_rotation.y


## It sets off, or stands from now on.
func walk(is_walking: bool) -> void:
	if _legs != null:
		_legs.walk(is_walking)
		# Nothing is closed while it is on its way.
		get_node("Slab").visible = not is_walking
	if _next != null:
		_next.walk(is_walking)
		_next.get_node("Slab").visible = false


## A building that walked stands with its front this way from now on.
func face(p_facing: int) -> void:
	facing = p_facing
	if _legs != null:
		_legs.stand_towards(BuildingData.angle_of(facing))
	if _next != null:
		_next.face(facing)


## It stamps on the ground.
func stomp() -> void:
	if _legs != null:
		_legs.stomp()


## Take over from the look a building had until now: where it points, and that it walks. Before
## this is added to the building.
func go_on_from(old: BuildingLook) -> void:
	_aim = old._aim
	_pattern = old._pattern
	show_harm(float(old._harm) / HARM_STEPS)
	if _legs != null and old._legs != null:
		_model.rotation.y = old._model.rotation.y
		if old._legs.is_walking():
			ready.connect(walk.bind(true), CONNECT_ONE_SHOT)


## How high it is, in world units.
func top() -> float:
	return _top


## Where its next shot comes from, in the world: the end of its barrel.
func muzzle() -> Vector3:
	if _barrels.is_empty():
		return global_position + Vector3.UP * _top * 0.85 + _aim.normalized() * 0.3
	var in_turn := barrels_in_turn()
	if not in_turn.is_empty():
		var middle := Vector3.ZERO
		for end: Vector3 in in_turn:
			middle += end / in_turn.size()
		return middle
	var barrel: Node3D = _barrels.keys()[0]
	var box := (barrel as MeshInstance3D).get_aabb()
	for part: Node in barrel.get_children():
		# What makes it longer.
		if part is MeshInstance3D and part.visible and part.name.begins_with("range"):
			box = box.merge(part.transform * (part as MeshInstance3D).get_aabb())
	var end := Vector3(box.get_center().x, box.get_center().y, box.end.z)
	if AttackAbility.of(data).is_lobbed:
		end = Vector3(end.x, box.end.y, lerpf(box.get_center().z, box.end.z, 0.7))
	elif _shot.count == 1 and _shot.barrels > 1:
		end.x += box.size.x * (float(_shots_fired % _shot.barrels) / (_shot.barrels - 1) - 0.5) * 0.6
	return (barrel.get_parent() as Node3D).global_transform * (_barrels[barrel] + end)


## Where each barrel ends, in the world, if they go off one after the other. See ShotLook.in_turn.
func barrels_in_turn() -> PackedVector3Array:
	var result := PackedVector3Array()
	if _shot.in_turn > 0.0:
		for barrel: Node3D in _barrels:
			var holder := barrel.get_parent() as Node3D
			if not holder.visible:
				continue   # it comes with an improvement
			var box := (barrel as MeshInstance3D).get_aabb()
			var end := box.end.z
			for part: Node in barrel.get_children():
				if part is MeshInstance3D and part.visible:
					end = maxf(end, (part.transform * (part as MeshInstance3D).get_aabb()).end.z)
			result.append(holder.global_transform * (
				_barrels[barrel] + Vector3(box.get_center().x, box.get_center().y, end)))
	return result


## How many seconds apart they do.
func barrel_gap() -> float:
	return _shot.in_turn * _shot_time


## The same for each of the shots of a salvo.
func muzzles(count: int) -> PackedVector3Array:
	return _eye.muzzles(count) if _eye != null else PackedVector3Array([muzzle()])


## Half of the line that its barrels stand along, in the world.
func barrel_side() -> Vector3:
	if _barrels.is_empty():
		return Vector3.ZERO
	var barrel: Node3D = _barrels.keys()[0]
	return (barrel.get_parent() as Node3D).global_basis.x * (
		(barrel as MeshInstance3D).get_aabb().size.x * 0.35)


# ---------------------------------------------------------------------------
# Going up
# ---------------------------------------------------------------------------

## Show how far along it is, from 0 to 1. At 1 the scaffold goes away.
func show_progress(fraction: float) -> void:
	if fraction > _built:
		_heat = 1.0
	_built = fraction
	if fraction >= 1.0:
		_end_work()
		return
	if _own_materials.is_empty():
		_begin_work()
	_set_line(_own_materials, "built", fraction)
	_show_scaffold(fraction)


## Show how far along the change into another level is, from 0 to 1. Below the line the
## building already is the next level, above it still the old one.
func show_change(next: BuildingData, fraction: float) -> void:
	if _next == null:
		_next = BuildingLook.create(next, facing)
		_next.name = "Next"
		_next.go_on_from(self)
		add_child(_next)
		_next.get_node("Slab").visible = false
		_top = maxf(_top, _next._top)
		_next._top = _top
		_next._own_materials = _next._make_own_materials()
		for material: ShaderMaterial in _next._own_materials:
			material.set_shader_parameter("has_lattice", 0.0)
		_begin_work()
	_heat = 1.0
	_next.hold("grow", fraction)
	_set_line(_next._own_materials, "built", fraction)
	_set_line(_own_materials, "gone", fraction)
	_show_scaffold(fraction)


## The change was called off.
func cancel_change() -> void:
	if _next == null:
		return
	_next.queue_free()
	_next = null
	_top = _height_of(_model)
	_end_work()


func _line_at(fraction: float) -> float:
	return lerpf(SLAB_HEIGHT, _top + 0.08, fraction)


## The scaffold only comes with the first work. A site that waits is just a lattice.
func _show_scaffold(fraction: float) -> void:
	if fraction <= 0.0:
		return
	if _scaffold == null:
		_scaffold = Scaffold.new(Vector2(data.turned(facing)), _top)
		add_child(_scaffold)
	_scaffold.show_at(_line_at(fraction))


func _begin_work() -> void:
	_own_materials = _make_own_materials()
	if _wall_ends != null:
		_wall_ends.visible = false
	if has_node("sign"):
		get_node("sign").visible = false
	set_process(true)


func _end_work() -> void:
	if _own_materials.is_empty():
		return
	_own_materials.clear()
	if _wall_ends != null:
		_wall_ends.visible = true
	_paint(_material())
	if _scaffold != null:
		_scaffold.fold_up()
		_scaffold = null
	if has_node("sign"):
		get_node("sign").visible = true
	_rest()


## Every part gets a material of its own, since each starts at another height.
func _make_own_materials() -> Array[ShaderMaterial]:
	var result: Array[ShaderMaterial] = []
	for part: MeshInstance3D in _parts(_model):
		var material: ShaderMaterial = _material().duplicate()
		var place := _place_in(part)
		material.set_shader_parameter("lift", place.origin.y)
		material.set_shader_parameter("stretch", place.basis.get_scale().y)
		part.material_override = material
		result.append(material)
	return result


func _set_line(materials: Array[ShaderMaterial], side: String, fraction: float) -> void:
	for material: ShaderMaterial in materials:
		material.set_shader_parameter(side, _line_at(fraction))
		material.set_shader_parameter("heat", _heat)


## A heavy blow pushes it a little, and it swings back.
func jolt(by: Vector3) -> void:
	if _legs != null or _model == null:
		return
	_jolt = by
	_jolt_left = JOLT_TIME
	set_process(true)


## Only looks with moving parts need to do something every frame.
func _rest() -> void:
	set_process(
		not _turrets.is_empty() or _eye != null or _torso != null or not _spinners.is_empty() or _legs != null
		or (_mover != null and _mover.is_playing()) or _jolt_left > 0.0)


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	if _legs != null:
		_legs.update(delta)
	if _eye != null:
		_eye.update(delta, _calm > CALM_AFTER and _built >= 1.0)
	if _mover != null:
		if _mover.is_playing():
			# The first pictures of a run take long, and that is when the Town Hall digs in.
			_mover.advance(minf(delta, LONGEST_STEP))
		elif _work != "" or _rounds > 0:
			_go_on()
		elif _own_materials.is_empty():
			_rest()
	if _torso != null:
		var is_calm := _calm > CALM_AFTER and _built >= 1.0
		if is_calm:
			var ahead := _turn_of(_model.get_node("waist")) if _aim != Vector3.ZERO else 0.0
			_torso.look_to(ahead + _scan(fposmod(_clock / SCAN_TIME, 1.0)) * SCAN_REACH)
		_torso.update(delta, is_calm)
	if _gullet != null:
		_gullet.update(delta)
	if _jolt_left > 0.0:
		_jolt_left = maxf(_jolt_left - delta, 0.0)
		var left := _jolt_left / JOLT_TIME
		_model.position = global_basis.inverse() * _jolt * left * left * cos((1.0 - left) * 14.0)
		if _jolt_left == 0.0:
			_rest()
	_clock += delta
	_calm += delta
	for part: Node3D in _spinners:
		var turns := _clock / SPIN_EVERY
		part.rotation.y = SPIN_STEP * (
			floorf(turns) + smoothstep(0.0, SPIN_TIME / SPIN_EVERY, fposmod(turns, 1.0)))
	if _calm > CALM_AFTER and data.model != null:
		var aside := _scan(fposmod(_clock / SCAN_TIME, 1.0)) * SCAN_REACH
		for turret: Node3D in _turrets:
			var ahead := _turn_of(turret) if _aim != Vector3.ZERO else 0.0
			turret.rotation.y = rotate_toward(turret.rotation.y, ahead + aside, SCAN_SPEED * delta)
	elif _aim != Vector3.ZERO:
		for turret: Node3D in _turrets:
			turret.rotation.y = rotate_toward(turret.rotation.y, _turn_of(turret), TURN_SPEED * delta)
	if _kick_left > 0.0:
		_kick_left = maxf(_kick_left - delta, 0.0)
		# Back at once, and slowly forward again.
		var back := pow(_kick_left / KICK_TIME, 2.0)
		var along := Vector3(0.0, -0.8, -0.6) if AttackAbility.of(data).is_lobbed else Vector3.FORWARD
		# Without a kick, the model moves its barrel by itself in "fire".
		if _shot.kick > 0.0:
			for barrel: Node3D in _barrels:
				barrel.position = _barrels[barrel] + along * _shot.kick * back
		for turret: Node3D in _turrets:
			turret.rotation.x = -deg_to_rad(_shot.rock) * back
	if _scaffold != null:
		_heat = maxf(_heat - delta / HEAT_TIME, 0.0)
		_scaffold.is_working = _heat > 0.0
		for material: ShaderMaterial in _own_materials:
			material.set_shader_parameter("heat", _heat)
