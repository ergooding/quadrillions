## Crackle — the bad reception of the drone: single snaps at no regular time, thicker for a while and
## then thinner, and more of them while the battle is loud. SoundMixer owns it. The player sets how
## much of it there is, and SoundRecipe has the rest.
class_name Crackle
extends AudioStreamPlayer

## The files begin with so many seconds of silence. Skipping a part of it puts a snap anywhere
## between two frames, or many of them would buzz.
const LEAD: float = 0.016
const MOST_AT_ONCE: int = 24
## At most so many begin in a frame, after a hitch too.
const MOST_NEW: int = 6

var recipe: SoundRecipe = null

## Seconds, for how the reception drifts.
var _time: float = randf() * 1000.0
var _drift := FastNoiseLite.new()
var _due: float = 0.0


func _ready() -> void:
	var all := AudioStreamPolyphonic.new()
	all.polyphony = MOST_AT_ONCE
	stream = all
	_drift.frequency = 1.0
	play()


## loudness is that of the battle at the microphone, from 0 to 1.
func update(zoom: float, loudness: float, delta: float) -> void:
	_time += delta
	var share := Settings.amount(&"sound_crackle") * Settings.amount(&"sound_microphone")
	if share <= 0.0:
		return
	var often := Settings.amount(&"sound_crackle_often")
	var pace := recipe.crackle_most * often * often * lerpf(1.0, recipe.crackle_far, zoom)
	pace += recipe.crackle_most_in_fight * Settings.amount(&"sound_crackle_fight") * loudness * loudness
	# Good and bad moments.
	pace *= exp(_drift.get_noise_1d(_time * recipe.crackle_drift) * 3.0)
	_due = minf(_due + pace * delta, MOST_NEW)
	var playback := get_stream_playback() as AudioStreamPlaybackPolyphonic
	while _due > 0.0:
		# The time to the next is as uneven as can be.
		_due -= -log(maxf(randf(), 0.001))
		playback.play_stream(
			recipe.crackle.pick_random(), randf() * LEAD,
			recipe.crackle_loudness + linear_to_db(share) - randf() * randf() * recipe.crackle_uneven,
			randf_range(0.7, 1.4))
