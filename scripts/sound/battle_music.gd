## BattleMusic — the music of a run. It brings the layers of a MusicPiece in and out with what is
## going on: calm, watchful while a wave is on its way, and battle. MusicTurns plays the pieces, and
## never changes them in a battle. It isn't heard through the drone's microphone. BattleSound owns
## it and tells it about every blow.
class_name BattleMusic
extends RefCounted

enum Mood { CALM, WATCHFUL, BATTLE }

## Seconds between two looks at who is on the way.
const LOOKING: float = 0.5

var recipe: SoundRecipe = null
var horde_manager: HordeManager = null
var mood: Mood = Mood.CALM
var heat: float = 0.0

var _turns := MusicTurns.new()
var _look_left: float = 0.0
var _stays: float = 0.0


func fill(mixer: SoundMixer) -> void:
	_turns.pieces = recipe.music
	_turns.bus = SoundMixer.MUSIC
	_turns.loudness = recipe.music_loudness
	_turns.layer_in = recipe.layer_in
	_turns.layer_out = recipe.layer_out
	mixer.add_child(_turns)


## Somebody is hit or dies. Called for every one, so it only counts.
func stir() -> void:
	heat = minf(heat + 1.0, recipe.heat_most)


## is_paused is true while time stands still. The music goes on, in the same mood.
func update(delta: float, is_paused: bool) -> void:
	if not is_paused:
		heat *= exp(-delta / recipe.heat_lasts)
		_stays -= delta
		_look_left -= delta
		if _look_left <= 0.0:
			_look_left = LOOKING
			_choose()
	_turns.update(delta, mood, mood != Mood.BATTLE)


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
