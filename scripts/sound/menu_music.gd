## MenuMusic — the music of the main menu and the campaign map, whose pieces take turns. It stands
## beside the scenes, so that it goes on from one of them to the other, and fades out when a run
## begins.
class_name MenuMusic
extends Node

const PIECES: Array[MusicPiece] = [
	preload("res://resources/sound_data/music/far_from_home.tres"),
	preload("res://resources/sound_data/music/empty_channel.tres"),
	preload("res://resources/sound_data/music/lamplight.tres"),
]
const LOUDNESS: float = -4.0
const SILENT: float = -60.0
## Seconds to come in and to go.
const FADE_IN: float = 2.0
const FADE_OUT: float = 2.5

static var _current: MenuMusic = null

var _turns := MusicTurns.new()
var _fade: float = SILENT
var _tween: Tween = null


## Call this on every screen outside of a run. It does nothing if the music is already on.
static func begin(tree: SceneTree) -> void:
	if not is_instance_valid(_current):
		_current = MenuMusic.new()
		# The root is busy while a scene is being put in.
		tree.root.add_child.call_deferred(_current)
	elif _current._tween != null and _current._tween.is_valid():
		_current._go(0.0, FADE_IN)


static func end() -> void:
	if is_instance_valid(_current) and _current.is_inside_tree():
		_current._go(SILENT, FADE_OUT).tween_callback(_current.queue_free)
		_current = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_turns.pieces = PIECES
	add_child(_turns)
	_go(0.0, FADE_IN)


## There are no buses outside of a run, so it asks for the volume itself.
func _process(delta: float) -> void:
	var share := Settings.amount(&"sound_volume") * Settings.amount(&"sound_music")
	_turns.loudness = LOUDNESS + _fade + linear_to_db(maxf(share, 0.0001))
	_turns.update(delta, BattleMusic.Mood.CALM, true)


func _go(loudness: float, time: float) -> Tween:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "_fade", loudness, time)
	return _tween
