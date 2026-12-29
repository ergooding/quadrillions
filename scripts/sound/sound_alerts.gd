## SoundAlerts — signals that are heard whatever else is going on, wherever the camera is, from the
## side on which something happens. Everything else gives way to them. BattleSound owns it.
class_name SoundAlerts
extends RefCounted

## One that has to wait for another is dropped after so many seconds.
const PATIENCE: float = 2.5

var recipe: SoundRecipe = null
var ear: SoundEar = null

var _mixer: SoundMixer = null
var _player: AudioStreamPlayer3D = null
var _on: SoundAlert = null
var _waits: Dictionary = {}   # SoundAlert -> seconds until it can come again
var _next: SoundAlert = null
var _next_at: Vector3 = Vector3.ZERO
var _next_left: float = 0.0


func fill(mixer: SoundMixer) -> void:
	_mixer = mixer
	_player = mixer.make_player(SoundMixer.ALERTS)


## False if it was heard a moment ago. For whoever has to work something out first.
func can_raise(alert: SoundAlert) -> bool:
	return alert != null and not _waits.has(alert)


func raise(alert: SoundAlert, at: Vector3) -> void:
	if not can_raise(alert):
		return
	if _player.playing and _on.rank >= alert.rank:
		if _next == null or _next.rank < alert.rank:
			_next = alert
			_next_at = at
			_next_left = PATIENCE
		return
	_play(alert, at)


func update(delta: float) -> void:
	for alert: SoundAlert in _waits.keys():
		_waits[alert] -= delta
		if _waits[alert] <= 0.0:
			_waits.erase(alert)
	if _next == null:
		return
	_next_left -= delta
	if _next_left <= 0.0:
		_next = null
	elif not _player.playing:
		var alert := _next
		_next = null
		if can_raise(alert):
			_play(alert, _next_at)


func _play(alert: SoundAlert, at: Vector3) -> void:
	_waits[alert] = alert.wait
	_on = alert
	_player.stream = alert.sound
	_player.volume_db = alert.loudness - (recipe.in_view_less if ear.is_in_view(at) else 0.0)
	SoundMixer.put(_player, ear.side(at, false))
	_player.play()
	_mixer.duck(alert.sound.get_length())
