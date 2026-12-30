## SoundMixer — the buses that all sound goes through, and what they do to it:
##
##   Alerts                       as they are
##   Music                        as it is, too
##   Direct <- Middle, Afar       clear and full, only heard while something is selected. What is
##                                further away comes through the other two, duller and with echo
##   Drone <- Crowds, Voices      through a small microphone that loses detail with distance
##   Crackle                      what its antenna adds
##
## Crowds give way for a moment whenever a voice is loud. BattleSound owns it. The buses stay when
## a run ends, and the next one takes them over.
class_name SoundMixer
extends Node3D

const ALERTS: StringName = &"Alerts"
const MUSIC: StringName = &"Music"
const DIRECT: StringName = &"Direct"
const MIDDLE: StringName = &"Middle"
const AFAR: StringName = &"Afar"
const DRONE: StringName = &"Drone"
const CRACKLE: StringName = &"Crackle"
const CROWDS: StringName = &"Crowds"
const VOICES: StringName = &"Voices"
## Each can only go to one before it. A later one is mixed first, so Voices has to come last for
## Crowds to hear it.
const ORDER: Array[Array] = [
	[ALERTS, &"Master"], [MUSIC, &"Master"], [DIRECT, &"Master"], [DRONE, &"Master"],
	[CRACKLE, &"Master"], [MIDDLE, DIRECT], [AFAR, DIRECT],
	[CROWDS, DRONE], [VOICES, DRONE],
]
## The highest that anybody hears, in hertz.
const ALL: float = 16000.0
## How far to the side something is at most, in degrees.
const WIDEST: float = 60.0

## True during a run, while it sets the volume of everything.
static var is_in_charge: bool = false

var recipe: SoundRecipe = null

var _low := AudioEffectHighPassFilter.new()
var _high := AudioEffectLowPassFilter.new()
var _drive := AudioEffectDistortion.new()
var _wall := AudioEffectLowPassFilter.new()   # over the direct feed and the music while the game is paused
var _radio: AudioStreamPlayer3D = null
var _crackle := Crackle.new()
var _sample: AudioStreamPlayer3D = null
var _sample_left: float = 0.0

var _muffled: float = 0.0
var _ducked: float = 0.0
var _duck_left: float = 0.0


func _ready() -> void:
	is_in_charge = true
	for entry: Array in ORDER:
		if AudioServer.get_bus_index(entry[0]) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, entry[0])
		var bus := AudioServer.get_bus_index(entry[0])
		AudioServer.set_bus_send(bus, entry[1])
		_set_effects(bus, [])
	_high.db = AudioEffectFilter.FILTER_24DB
	_low.db = AudioEffectFilter.FILTER_12DB
	# A little honk at both ends of the band, as small speakers and microphones have.
	_high.resonance = 0.55
	_low.resonance = 0.5
	_wall.db = AudioEffectFilter.FILTER_12DB
	_drive.mode = AudioEffectDistortion.MODE_ATAN
	_drive.keep_hf_hz = ALL
	# It turns itself down when it gets loud.
	var gain := AudioEffectCompressor.new()
	gain.threshold = -16.0
	gain.ratio = 4.0
	gain.attack_us = 4000.0
	gain.release_ms = 220.0
	gain.gain = recipe.drone_gain
	_set_effects(_bus(DRONE), [_low, _drive, _high, gain])
	# Slow enough to let the crack of a gun through before it holds back what follows.
	var press := AudioEffectCompressor.new()
	press.threshold = -8.0
	press.ratio = 3.0
	press.attack_us = 12000.0
	press.release_ms = 140.0
	_set_effects(_bus(DIRECT), [press, _wall])
	_set_effects(_bus(MIDDLE), _distance(recipe.middle_highest, recipe.middle_echo, 0.45, 18.0))
	_set_effects(_bus(AFAR), _distance(recipe.afar_highest, recipe.afar_echo, 0.85, 55.0))
	_set_effects(_bus(MUSIC), [_wall])
	var give_way := AudioEffectCompressor.new()
	give_way.sidechain = VOICES
	give_way.threshold = -14.0
	give_way.ratio = 2.5
	give_way.attack_us = 3000.0
	give_way.release_ms = 160.0
	_set_effects(_bus(CROWDS), [give_way])
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -1.0
	_set_effects(0, [limiter])

	# Far below the map, though nothing depends on where it is: whatever plays is put around it,
	# only to be on the left or right.
	position = Vector3(0.0, -500.0, 0.0)
	var listener := AudioListener3D.new()
	add_child(listener)
	listener.make_current()
	_radio = make_player(DRONE)
	_radio.stream = recipe.radio
	_radio.play()
	_crackle.recipe = recipe
	_crackle.bus = CRACKLE
	add_child(_crackle)
	_sample = make_player(VOICES)


## What the air and the ground do to a sound on its way. size is that of the space that echoes, from
## 0 to 1, and later is when the echo begins, in milliseconds.
func _distance(highest: float, echo: float, size: float, later: float) -> Array:
	var air := AudioEffectLowPassFilter.new()
	air.cutoff_hz = highest
	air.db = AudioEffectFilter.FILTER_12DB
	var space := AudioEffectReverb.new()
	space.room_size = size
	space.damping = 0.6
	space.spread = 1.0
	space.hipass = 0.12   # or the bass becomes mud
	space.predelay_msec = later
	space.predelay_feedback = 0.15
	space.wet = echo
	space.dry = 1.0 - echo * 0.5
	return [air, space]


func _exit_tree() -> void:
	is_in_charge = false
	AudioServer.set_bus_volume_db(0, 0.0)
	_set_effects(0, [])


## A player that is only on a side, and as loud as it is told to be.
func make_player(bus: StringName) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.bus = bus
	player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	player.attenuation_filter_cutoff_hz = 20500.0   # off
	player.panning_strength = 1.6
	player.max_db = 6.0
	player.area_mask = 0
	player.position = Vector3.FORWARD
	add_child(player)
	return player


## From -1 to 1.
static func put(player: AudioStreamPlayer3D, side: float) -> void:
	player.position = Vector3.FORWARD.rotated(Vector3.UP, -deg_to_rad(side * WIDEST))


## Everything but the alerts gives way for so many seconds.
func duck(time: float) -> void:
	_duck_left = maxf(_duck_left, time)


func update(ear: SoundEar, delta: float) -> void:
	# In the settings, the player should hear what a change does.
	var is_muffled := get_tree().paused and not SettingsWindow.is_open()
	_muffled = move_toward(_muffled, 1.0 if is_muffled else 0.0, delta * 5.0)
	_duck_left -= delta
	_ducked = move_toward(_ducked, 1.0 if _duck_left > 0.0 else 0.0,
		delta * (40.0 if _duck_left > 0.0 else 2.0))

	var how := Settings.amount(&"sound_microphone")
	var zoom := ear.zoom
	var lowest := lerpf(20.0, _between(recipe.lowest_near, recipe.lowest_far, zoom), how)
	# Or nothing would be left between the two.
	_low.cutoff_hz = _between(lowest, minf(recipe.pause_lowest, lowest), _muffled)
	var highest := _between(ALL, _between(recipe.highest_near, recipe.highest_far, zoom), how)
	_high.cutoff_hz = _between(highest, minf(recipe.pause_highest, highest), _muffled)
	_drive.drive = (lerpf(recipe.drive_near, recipe.drive_far, zoom)
		+ recipe.drive_more * Settings.amount(&"sound_overdrive")) * how
	_radio.volume_db = (lerpf(recipe.radio_near, recipe.radio_far, zoom)
		+ _db(how) + _db(Settings.amount(&"sound_hiss")))
	_crackle.update(zoom, _loudness(), delta)
	_play_samples(delta)
	_wall.cutoff_hz = _between(ALL, recipe.pause_highest, _muffled)

	var less := -recipe.pause_less * _muffled - recipe.duck * _ducked
	AudioServer.set_bus_volume_db(_bus(DRONE), less - recipe.feed_rest * ear.feed)
	AudioServer.set_bus_volume_db(_bus(CRACKLE), less - recipe.feed_rest * ear.feed)
	AudioServer.set_bus_volume_db(_bus(DIRECT), less + _db(ear.feed))
	AudioServer.set_bus_volume_db(_bus(MUSIC), _db(Settings.amount(&"sound_music"))
		- recipe.pause_less * _muffled - recipe.music_duck * _ducked)
	AudioServer.set_bus_volume_db(_bus(ALERTS), _db(Settings.amount(&"sound_alerts")))
	AudioServer.set_bus_volume_db(0, _db(Settings.amount(&"sound_volume")))


## How loud the battle is right now at the drone, from 0 to 1.
func _loudness() -> float:
	var peak := maxf(
		AudioServer.get_bus_peak_volume_left_db(_bus(VOICES), 0),
		AudioServer.get_bus_peak_volume_right_db(_bus(VOICES), 0))
	return clampf(inverse_lerp(recipe.quiet, recipe.loud, peak), 0.0, 1.0)


## Time stands still in the settings, so there is something to hear the microphone with.
func _play_samples(delta: float) -> void:
	if not SettingsWindow.is_showing("Microphone"):
		return
	_sample_left -= delta
	if _sample_left > 0.0:
		return
	_sample_left = randf_range(0.3, 1.1)
	var kind: SoundKind = [
		recipe.shot, recipe.shot, recipe.blow_on_unit, recipe.blow_on_unit, recipe.burst,
		recipe.explosion].pick_random()
	_sample.stream = kind.sounds.pick_random()
	_sample.volume_db = kind.loudness + kind.makeup
	put(_sample, randf_range(-0.7, 0.7))
	_sample.play()


static func _bus(id: StringName) -> int:
	return AudioServer.get_bus_index(id)


static func _db(share: float) -> float:
	return linear_to_db(maxf(share, 0.0001))


## Between two frequencies, in even steps for the ear.
static func _between(from: float, to: float, share: float) -> float:
	return from * pow(to / from, share)


static func _set_effects(bus: int, effects: Array) -> void:
	while AudioServer.get_bus_effect_count(bus) > 0:
		AudioServer.remove_bus_effect(bus, 0)
	for effect: AudioEffect in effects:
		AudioServer.add_bus_effect(bus, effect)
