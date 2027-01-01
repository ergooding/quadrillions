## PiecePlayer — plays one MusicPiece over and over: all of its layers at once, each as loud as the
## mood wants it. MusicTurns makes one for each piece that is heard.
class_name PiecePlayer
extends AudioStreamPlayer

const SILENT: float = 0.0001

var piece: MusicPiece = null
var layer_in: float = 2.5
var layer_out: float = 6.0

var _layers := AudioStreamSynchronized.new()
var _shares: Array[float] = []
var _left: float = 0.0


func begin(new_piece: MusicPiece, mood: BattleMusic.Mood, rounds: int) -> void:
	piece = new_piece
	_layers.stream_count = piece.layers.size()
	for i: int in range(piece.layers.size()):
		var layer := piece.layers[i]
		layer.sound.loop = true
		_layers.set_sync_stream(i, layer.sound)
		_shares.append(layer.share_in(mood))
		_set_volume(i)
	_left = piece.layers[0].sound.get_length() * rounds
	stream = _layers
	volume_db = linear_to_db(SILENT)
	play()


## Seconds until it has been played as often as it should.
func rounds_left() -> float:
	return _left


## share: how much of it is heard beside another piece, from 0 to 1. Less than 0 is 0, too.
func mix(delta: float, mood: BattleMusic.Mood, share: float, loudness: float) -> void:
	_left -= delta
	volume_db = loudness + _loud(clampf(share, 0.0, 1.0))
	for i: int in range(_shares.size()):
		var wanted := piece.layers[i].share_in(mood)
		if _shares[i] == wanted:
			continue
		var time := layer_in if wanted > _shares[i] else layer_out
		_shares[i] = move_toward(_shares[i], wanted, delta / time)
		_set_volume(i)


func _set_volume(layer: int) -> void:
	_layers.set_sync_stream_volume(layer, _loud(_shares[layer]))


## The square root keeps it as loud while one takes over from another.
func _loud(share: float) -> float:
	return linear_to_db(maxf(sqrt(share), SILENT))
