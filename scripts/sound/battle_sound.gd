## BattleSound — what the player hears. Made by main.gd as a child (NOT an autoload). It only
## listens, and nothing in the game depends on it.
##
## HordeManager, UnitManager and Shots tell it what happens in a fight, and the rest it hears from
## signals. Its parts do the work: SoundVoices for what is heard once, CrowdSounds for the swarm,
## SoundAlerts for what must never be missed, SoundEar for where the player listens from, and
## SoundMixer for what the microphones make of it. The numbers are in a SoundRecipe.
class_name BattleSound
extends Node

# Set by main.gd before add_child.
var recipe: SoundRecipe = null
var horde_manager: HordeManager = null
var unit_manager: UnitManager = null
var camera_rig: CameraRig = null
var vision: Vision = null
var selection: Selection = null
var fire: Fire = null

var ear := SoundEar.new()
var voices := SoundVoices.new()
var crowds := CrowdSounds.new()
var alerts := SoundAlerts.new()
var mixer := SoundMixer.new()

## What is always heard of the selected thing.
var _own: AudioStreamPlayer3D = null
var _switch: AudioStreamPlayer3D = null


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
	_own = mixer.make_player(SoundMixer.DIRECT)
	_own.volume_db = recipe.own_loudness
	_switch = mixer.make_player(SoundMixer.ALERTS)

	horde_manager.exploded.connect(func(at: Vector3, push: Push, _color: Color) -> void:
		voices.hear(recipe.explosion, at, push.radius))
	horde_manager.burst.connect(func(at: Vector3, _radius: float, _color: Color) -> void:
		voices.hear(recipe.burst, at))
	horde_manager.wave_started.connect(_on_wave_started)
	unit_manager.unit_lost.connect(func(unit: PlayerUnit) -> void:
		alerts.raise(recipe.unit_lost, unit.position))
	BuildGrid.building_damaged.connect(_on_building_damaged)
	BuildGrid.building_destroyed.connect(_on_building_destroyed)
	fire.broke_out.connect(func(at: Vector3) -> void: alerts.raise(recipe.fire, at))


func _process(delta: float) -> void:
	_follow_selection(delta)
	ear.look()
	mixer.update(ear, delta)
	alerts.update(delta)
	voices.update(delta)
	crowds.update(delta)


# ---------------------------------------------------------------------------
# For those who fight. They call this for every hit, so it has to be quick.
# ---------------------------------------------------------------------------

## Something is shot from a spot.
func shot(at: Vector3, look: ShotLook) -> void:
	voices.hear(look.sound if look.sound != null else recipe.shot, at)


## A shell comes down without an explosion.
func landed(at: Vector3) -> void:
	voices.hear(recipe.landing, at)


## Somebody strikes by hand. What they hit is heard as well.
func struck(data: EntityData, at: Vector3) -> void:
	if data.sound != null:
		voices.hear(data.sound.strike, at)


## A native died.
func native_died(data: EnemyData, at: Vector3) -> void:
	var usual := recipe.large_death if data.weight >= recipe.large_from else recipe.small_death
	voices.hear(_death_of(data, usual), at)


## A native hit a building or a unit of the player's.
func building_hit(at: Vector3) -> void:
	voices.hear(recipe.blow_on_building, at)


func unit_hit(data: UnitData, at: Vector3, is_dead: bool) -> void:
	voices.hear(_death_of(data, recipe.large_death) if is_dead else recipe.blow_on_unit, at)


static func _death_of(data: EntityData, usual: SoundKind) -> SoundKind:
	return data.sound.death if data.sound != null and data.sound.death != null else usual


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
	var loop := recipe.building
	var data: EntityData = null
	if next is PlayerUnit:
		loop = recipe.unit
		data = next.data
	elif next is HordeUnit:
		loop = recipe.native
		data = next.data
	elif next is Node3D:
		data = next.get_meta("building_data", null)
	if data != null and data.sound != null and data.sound.own != null:
		loop = data.sound.own
	if _own.stream != loop or not _own.playing:
		_own.stream = loop
		_own.play(randf() * loop.get_length())
