## MenuMusic — the music of the main menu and the campaign map. It stands beside the scenes, so
## that it goes on from one of them to the other, and fades out when a run begins.
class_name MenuMusic
extends AudioStreamPlayer

const PIECE: AudioStreamOggVorbis = preload("res://resources/music/far_from_home.ogg")
const LOUDNESS: float = -4.0
const SILENT: float = -60.0
## Seconds to come in and to go.
const FADE_IN: float = 2.0
const FADE_OUT: float = 2.5

static var _current: MenuMusic = null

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
	var piece := PIECE
	piece.loop = true
	stream = piece
	Settings.changed.connect(_apply)
	_apply()
	play()
	_go(0.0, FADE_IN)


func _go(loudness: float, time: float) -> Tween:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(func(value: float) -> void:
		_fade = value
		_apply(), _fade, loudness, time)
	return _tween


## There are no buses outside of a run, so it asks for the volume itself.
func _apply() -> void:
	var share := Settings.amount(&"sound_volume") * Settings.amount(&"sound_music")
	volume_db = LOUDNESS + _fade + linear_to_db(maxf(share, 0.0001))
