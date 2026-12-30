## CommsVoice — how a Speaker sounds: something short when they begin, and then a chatter for as long
## as their letters appear. CommsPanel owns it. It works on every screen, with a run or without.
class_name CommsVoice
extends Node

var _speaker: Speaker = null
var _opening := AudioStreamPlayer.new()
var _voice := AudioStreamPlayer.new()
var _wait: float = 0.0
var _last: AudioStream = null


func _ready() -> void:
	add_child(_opening)
	add_child(_voice)


func begin(speaker: Speaker) -> void:
	_speaker = speaker
	_opening.stream = speaker.opening
	if speaker.opening != null:
		_opening.volume_db = speaker.opening_loudness + _set_loudness()
		_opening.play()


## Call it every frame while letters appear, with the one that came last. It is silent between
## words, which gives the chatter the rhythm of the sentence.
func chatter(letter: String, delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or _speaker.voice.is_empty() or letter in " .,?'":
		return
	_wait = _speaker.voice_pace
	# Never the same twice in a row, or it would buzz.
	var others := _speaker.voice.filter(func(each: AudioStream) -> bool: return each != _last)
	_last = _speaker.voice[0] if others.is_empty() else others.pick_random()
	_voice.stream = _last
	_voice.pitch_scale = 1.0 + randf_range(-1.0, 1.0) * _speaker.voice_spread
	_voice.volume_db = _speaker.voice_loudness + _set_loudness()
	_voice.play()


## What the player has set. In a run the SoundMixer takes care of the volume of everything.
func _set_loudness() -> float:
	var share := Settings.amount(&"sound_comms")
	if not SoundMixer.is_in_charge:
		share *= Settings.amount(&"sound_volume")
	return linear_to_db(maxf(share, 0.0001))
