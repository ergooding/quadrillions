## MusicTurns — plays several pieces in turn. It begins with any of them but the one that was heard
## last, and after a few rounds the next one takes over. BattleMusic has one for a run, and
## MenuMusic another for everything outside of it. Whoever has it calls update every frame.
class_name MusicTurns
extends Node

## So many times a piece is played before it is the turn of another.
const ROUNDS: int = 2
## Seconds from one piece to the next. The old one is nearly gone when the new one is heard, because
## they differ in key and pace.
const CHANGE: float = 7.0

## What was heard, the latest at the end. It outlives a run, so that the next doesn't begin alike.
static var _heard: Array[MusicPiece] = []

# Set before add_child.
var pieces: Array[MusicPiece] = []
var bus: StringName = &"Master"
## Seconds for a layer to come in and to go when the mood changes.
var layer_in: float = 2.5
var layer_out: float = 6.0

## Decibels for all of it.
var loudness: float = 0.0

var _now: PiecePlayer = null
var _before: PiecePlayer = null
var _changed: float = 1.0
## Its own, so that music never changes what else is left to chance.
var _chance := RandomNumberGenerator.new()


func _ready() -> void:
	_chance.randomize()
	if not pieces.is_empty():
		_now = _begin(BattleMusic.Mood.CALM)


## may_change is false while it isn't a good moment for another piece. It then waits.
func update(delta: float, mood: BattleMusic.Mood, may_change: bool) -> void:
	if _now == null:
		return
	if may_change and _before == null and pieces.size() > 1 and _now.rounds_left() <= 0.0:
		_before = _now
		_now = _begin(mood)
		_changed = 0.0
	if _before != null:
		_changed = minf(_changed + delta / CHANGE, 1.0)
		_before.mix(delta, mood, 1.0 - _changed * 1.6, loudness)
		if _changed >= 1.0:
			_before.queue_free()
			_before = null
	_now.mix(delta, mood, _changed * 1.6 - 0.6, loudness)


## The piece that is on, or is coming in.
func current() -> MusicPiece:
	return _now.piece if _now != null else null


func _begin(mood: BattleMusic.Mood) -> PiecePlayer:
	var others := pieces.duplicate()
	if others.size() > 1:
		for i: int in range(_heard.size() - 1, -1, -1):
			if others.has(_heard[i]):
				others.erase(_heard[i])
				break
	var piece: MusicPiece = others[_chance.randi_range(0, others.size() - 1)]
	_heard.erase(piece)
	_heard.append(piece)
	var player := PiecePlayer.new()
	player.layer_in = layer_in
	player.layer_out = layer_out
	player.bus = bus
	add_child(player)
	player.begin(piece, mood, ROUNDS)
	return player
