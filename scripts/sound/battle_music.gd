## BattleMusic — plays a MusicPiece and brings its layers in and out with what is going on: calm,
## watchful while a wave is on its way, and battle. It isn't heard through the drone's microphone.
## BattleSound owns it and tells it about every blow.
class_name BattleMusic
extends RefCounted

enum Mood { CALM, WATCHFUL, BATTLE }

## Seconds between two looks at who is on the way.
const LOOKING: float = 0.5

var recipe: SoundRecipe = null
var horde_manager: HordeManager = null
var mood: Mood = Mood.CALM
var heat: float = 0.0

var _stream := AudioStreamSynchronized.new()
var _shares: Array[float] = []
var _look_left: float = 0.0
var _stays: float = 0.0


func fill(mixer: SoundMixer) -> void:
	if recipe.music == null:
		return
	_stream.stream_count = recipe.music.layers.size()
	for i: int in range(recipe.music.layers.size()):
		var layer := recipe.music.layers[i]
		layer.sound.loop = true
		_stream.set_sync_stream(i, layer.sound)
		_shares.append(layer.share_in(mood))
		_set_volume(i)
	var player := AudioStreamPlayer.new()
	player.stream = _stream
	player.bus = SoundMixer.MUSIC
	player.volume_db = recipe.music_loudness
	mixer.add_child(player)
	player.play()


## Somebody is hit or dies. Called for every one, so it only counts.
func stir() -> void:
	heat = minf(heat + 1.0, recipe.heat_most)


## is_paused is true while time stands still. The music goes on, in the same mood.
func update(delta: float, is_paused: bool) -> void:
	if recipe.music == null:
		return
	if not is_paused:
		heat *= exp(-delta / recipe.heat_lasts)
		_stays -= delta
		_look_left -= delta
		if _look_left <= 0.0:
			_look_left = LOOKING
			_choose()
	for i: int in range(_shares.size()):
		var wanted := recipe.music.layers[i].share_in(mood)
		if _shares[i] == wanted:
			continue
		var time := recipe.layer_in if wanted > _shares[i] else recipe.layer_out
		_shares[i] = move_toward(_shares[i], wanted, delta / time)
		_set_volume(i)


func _choose() -> void:
	var next := Mood.CALM
	if heat >= (recipe.battle_until if mood == Mood.BATTLE else recipe.battle_from):
		next = Mood.BATTLE
	elif horde_manager.raider_count() > 0 or heat >= recipe.battle_until:
		next = Mood.WATCHFUL
	if next == mood:
		return
	if next < mood and _stays > 0.0:
		return
	mood = next
	_stays = recipe.mood_lasts


func _set_volume(layer: int) -> void:
	# The square root keeps it as loud while one takes over from another.
	_stream.set_sync_stream_volume(layer, linear_to_db(maxf(sqrt(_shares[layer]), 0.0001)))
