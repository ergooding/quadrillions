## BattleSound — what the player hears. Made by main.gd as a child (NOT an autoload). It only
## listens, and nothing in the game depends on it.
##
## HordeManager, UnitManager and Shots tell it what happens in a fight, and the rest it hears from
## signals. Its parts do the work: SoundVoices for what is heard once, CrowdSounds for the swarm,
## SoundAlerts for what must never be missed, BattleMusic for the music, SoundEar for where the player listens from, and
## SoundMixer for what the microphones make of it. The numbers are in a SoundRecipe.
class_name BattleSound
extends Node

## How long the sound of something lasts that is drawn for its next shot, in seconds.
const DRAWS_FOR: float = 0.9

# Set by main.gd before add_child.
var recipe: SoundRecipe = null
var horde_manager: HordeManager = null
var unit_manager: UnitManager = null
var lowering: Lowering = null
var camera_rig: CameraRig = null
var vision: Vision = null
var selection: Selection = null
var fire: Fire = null
var fluids: Fluids = null

var ear := SoundEar.new()
var voices := SoundVoices.new()
var crowds := CrowdSounds.new()
var alerts := SoundAlerts.new()
var music := BattleMusic.new()
var mixer := SoundMixer.new()

## What is always heard of the selected thing.
var _own: AudioStreamPlayer3D = null
var _switch: AudioStreamPlayer3D = null
## Those whose steps are heard: who -> [where it was, how far it is to its next step, whether it was in water].
var _walks: Dictionary = {}
## How many giants have walked since the last frame, and in the one before.
var _giants: int = 0
var _giants_before: int = 0


func _ready() -> void:
	mixer.recipe = recipe
	add_child(mixer)
	ear.recipe = recipe
	ear.camera_rig = camera_rig
	voices.recipe = recipe
	voices.ear = ear
	voices.vision = vision
	voices.fill(mixer)
	crowds.recipe = recipe
	crowds.ear = ear
	crowds.horde_manager = horde_manager
	crowds.fill(mixer)
	alerts.recipe = recipe
	alerts.ear = ear
	alerts.fill(mixer)
	music.recipe = recipe
	music.horde_manager = horde_manager
	music.fill(mixer)
	_own = mixer.make_player(SoundMixer.DIRECT)
	_own.volume_db = recipe.own_loudness
	_switch = mixer.make_player(SoundMixer.ALERTS)

	horde_manager.exploded.connect(func(at: Vector3, push: Push, _color: Color) -> void:
		voices.hear(recipe.explosion, at, push.radius))
	horde_manager.burst.connect(func(at: Vector3, _radius: float, _color: Color) -> void:
		voices.hear(recipe.burst, at))
	horde_manager.deaths.came_off.connect(_on_came_off)
	horde_manager.deaths.came_down.connect(func(at: Vector3, _radius: float) -> void:
		voices.hear(recipe.landing, at))
	horde_manager.wave_started.connect(_on_wave_started)
	unit_manager.unit_lost.connect(func(unit: PlayerUnit) -> void:
		alerts.raise(recipe.unit_lost, unit.position))
	BuildGrid.building_damaged.connect(_on_building_damaged)
	BuildGrid.building_destroyed.connect(_on_building_destroyed)
	lowering.moved.connect(func(buildings: Array[Node3D], _goes_down: bool) -> void:
		if not buildings.is_empty():
			voices.hear(recipe.lowering, buildings[buildings.size() / 2].position))
	fire.broke_out.connect(func(at: Vector3) -> void: alerts.raise(recipe.fire, at))


func _process(delta: float) -> void:
	_follow_selection(delta)
	ear.look()
	mixer.update(ear, delta)
	alerts.update(delta)
	voices.update(delta)
	crowds.update(delta)
	music.update(delta, get_tree().paused)
	if not get_tree().paused:
		_hear_steps()


# ---------------------------------------------------------------------------
# For those who fight. They call this for every hit, so it has to be quick.
# ---------------------------------------------------------------------------

## Something is shot from a spot.
func shot(at: Vector3, look: ShotLook) -> void:
	voices.hear(look.sound if look.sound != null else recipe.shot, at)


## A blast begins to build up, and is let go of after its wind_up.
func builds_up(at: Vector3, look: ShotLook) -> void:
	voices.hear(look.build_up, at)


## Something that is drawn or wound up between two shots has shot, and does that so that the next one
## comes when it is done. seconds is how long until then.
func draws(at: Vector3, look: ShotLook, seconds: float) -> void:
	voices.hear_later(look.build_up, at, maxf(seconds - DRAWS_FOR, 0.0))


## Something has fired all of its rounds, and loads.
func reloads(at: Vector3, look: ShotLook) -> void:
	voices.hear(look.reload, at)


## A shell comes down without an explosion.
func landed(at: Vector3) -> void:
	voices.hear(recipe.landing, at)


## Somebody strikes by hand: who is a PlayerUnit or a HordeUnit. What they hit is heard as well.
func struck(who: Object, data: EntityData, at: Vector3) -> void:
	if data.sound == null:
		return
	var is_selected := ear.subject != null and (
		selection.own_units.has(who) if who is PlayerUnit else selection.units.has(who))
	voices.hear(data.sound.strike, at, 1.0, is_selected)


## An attack hurts a native. It is heard where a shot arrives, and when. A blow by hand is heard
## from whoever strikes, see struck.
func native_hit(data: EnemyData, at: Vector3, way: Vector3, attack: AttackAbility) -> void:
	if attack == null or not attack.is_ranged() or data.made_of() == null or data.made_of().hit == null:
		return
	var look := attack.look
	if look != null and look.is_beam:
		return
	var is_there := attack.is_lobbed or look == null
	voices.hear_later(data.made_of().hit, at, 0.0 if is_there else way.length() / look.speed)


## A native died.
func native_died(data: EnemyData, at: Vector3) -> void:
	var usual := recipe.large_death if data.weight >= recipe.large_from else recipe.small_death
	voices.hear(_death_of(data, usual), at)
	music.stir()


## A native hit a building or a unit of the player's.
func building_hit(data: BuildingData, at: Vector3) -> void:
	_hear_blow(data, at)
	music.stir()


func unit_hit(data: UnitData, at: Vector3, is_dead: bool) -> void:
	if is_dead:
		voices.hear(_death_of(data, recipe.large_death), at)
	else:
		_hear_blow(data, at)
	music.stir()


## A part of a large local fell off.
func _on_came_off(data: EntityData, at: Vector3) -> void:
	voices.hear(recipe.landing, at)
	_hear_blow(data, at)


func _hear_blow(data: EntityData, at: Vector3) -> void:
	var substance := data.made_of()
	if substance != null and substance.blow != null:
		voices.hear(substance.blow, at)


static func _death_of(data: EntityData, usual: SoundKind) -> SoundKind:
	return data.sound.death if data.sound != null and data.sound.death != null else usual


# ---------------------------------------------------------------------------
# Steps
# ---------------------------------------------------------------------------

## Whoever is selected is heard as it walks, everybody in it, so that an army is a cacophony.
## Giants always are, and so is everybody who walks through something wet. Nobody makes a noise
## while standing.
func _hear_steps() -> void:
	var before := _walks
	_walks = {}
	_giants_before = _giants
	_giants = 0
	for unit: PlayerUnit in unit_manager.units:
		var set := unit.data.sound
		if set == null or set.step == null or unit.flight != null:
			continue
		var is_selected := selection.own_units.has(unit)
		var is_in_water := unit.depth >= Wading.LEAST_DEPTH
		var length := set.step_length if set.step_length > 0.0 else unit.data.stride
		if unit.squad == null:
			_walk(unit, unit.position, set, length, is_selected, unit.data.radius, is_in_water, before)
			continue
		for member: Squad.Member in unit.squad.members:
			if member.flight == null:
				_walk(
					member, member.position, set, length, is_selected, unit.data.radius, is_in_water, before)
	for u: HordeUnit in horde_manager.giants:
		if u.is_seen:
			_walk(u, u.drawn_position(), u.data.sound, u.data.sound.step_length, false, u.data.radius, false, before)
	for building: Node3D in BuildGrid.walking_buildings():
		var data: BuildingData = building.get_meta("building_data")
		var set := data.sound
		if set != null and set.step != null:
			_walk(
				building, building.position, set, set.step_length,
				selection.buildings.has(building), data.footprint.x * 0.5, false, before)


func _walk(
		who: Object, at: Vector3, set: SoundSet, length: float, is_selected: bool,
		radius: float, is_in_water: bool, before: Dictionary) -> void:
	var walk: Array = before.get(who, [])
	if walk.is_empty():
		# Nobody in a group walks in step.
		walk = [at, randf() * length, is_in_water]
	var way := Vector2(at.x - walk[0].x, at.z - walk[0].z).length()
	walk[0] = at
	if set.is_always_heard and way > 0.0:
		_giants += 1
	walk[1] -= way
	var goes_in: bool = is_in_water and not walk[2]
	_walks[who] = walk
	if walk[1] > 0.0 and not goes_in:
		return
	walk[1] = length
	# Only now, so that nobody who fights at the edge goes in again and again.
	walk[2] = is_in_water
	_hear_wet(at, radius, is_in_water, goes_in, is_selected)
	# Under water a foot makes no noise of its own, but the motor of a giant does.
	if set.is_always_heard or is_selected and not is_in_water:
		var is_one_of_many := set.step_in_group != null and _giants_before >= recipe.giants_from
		voices.hear(set.step_in_group if is_one_of_many else set.step, at, 1.0, is_selected)


## The same step, by what it goes through.
func _hear_wet(at: Vector3, radius: float, is_in_water: bool, goes_in: bool, is_selected: bool) -> void:
	var size := maxf(radius / recipe.wet_radius, 1.0)
	if is_in_water:
		voices.hear(recipe.slosh, at, size * (recipe.plunge if goes_in else 1.0), is_selected)
	elif fluids.core.amount_at(at) >= recipe.goo_from:
		voices.hear(recipe.goo, at, size, is_selected)


# ---------------------------------------------------------------------------
# Alerts
# ---------------------------------------------------------------------------

func _on_wave_started(_index: int, _size: int) -> void:
	var senders := horde_manager.get_wave_spawner().current_senders()
	var at := ear.subject_at
	if not senders.is_empty():
		at = senders.reduce(func(sum: Vector3, sender: NativeBuilding) -> Vector3:
			return sum + sender.position, Vector3.ZERO) / senders.size()
	alerts.raise(recipe.wave, at)


func _on_building_damaged(building: Node3D, _health: float) -> void:
	if not alerts.can_raise(recipe.attack) and not alerts.can_raise(recipe.home_attack):
		return
	var is_home := building == BuildGrid.get_unique("town_hall")
	alerts.raise(recipe.home_attack if is_home else recipe.attack, building.position)


func _on_building_destroyed(building: Node3D, _data: BuildingData) -> void:
	voices.hear(recipe.collapse, building.position)
	alerts.raise(recipe.breach, building.position)


# ---------------------------------------------------------------------------
# The direct feed
# ---------------------------------------------------------------------------

## Listen to whatever leads the selection, for as long as it is selected.
func _follow_selection(delta: float) -> void:
	var next: Variant = selection.leader() if Settings.is_on(&"sound_direct") else null
	if next is Object and not is_instance_valid(next):
		next = null
	if not is_same(next, ear.subject):
		_change_over(next)
	if ear.subject != null:
		ear.subject_at = ear.subject.position
	ear.feed = move_toward(ear.feed, 0.0 if ear.subject == null else 1.0, delta / recipe.feed_time)
	if ear.feed <= 0.0 and _own.playing:
		_own.stop()


func _change_over(next: Variant) -> void:
	ear.subject = next
	_switch.stream = recipe.switch.sounds[0]
	_switch.volume_db = recipe.switch.loudness - (6.0 if next == null else 0.0)
	_switch.play()
	if next == null:
		return
	ear.feed = 0.0
	# Whoever moves is only heard by what it does.
	var data: BuildingData = null if not next is Node3D else next.get_meta("building_data", null)
	if data == null or MoveAbility.of(data) != null:
		_own.stop()
		return
	var loop := recipe.building
	if data.sound != null and data.sound.own != null:
		loop = data.sound.own
	if _own.stream != loop or not _own.playing:
		_own.stream = loop
		_own.play(randf() * loop.get_length())
