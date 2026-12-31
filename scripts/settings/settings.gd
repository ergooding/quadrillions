## Settings — what the player has set about the game itself, rather than about a run. An
## autoload: it reads the file at startup, applies what is in it, and tells who listens. F3,
## F4 and F10 are read here, so that they work on every screen. SettingsWindow shows it all.
extends Node

signal changed

const PATH: String = "user://settings.cfg"
const SECTION: String = "settings"
const WIDE_LINES: float = 1080.0
const SMALLEST_WIDE: float = 0.75

## Everything there is, with what it is for somebody who never changed it.
const DEFAULTS: Dictionary = {
	&"feed_on": true,         ## see DroneFeed
	&"feed_strength": 0.35,   ## from 0 to 1, like the next five
	&"feed_interference": 0.2,
	&"feed_glow": 0.05,
	&"feed_afterimage": 0.1,
	&"feed_softness": 0.15,
	&"feed_glass": 0.5,
	&"feed_blasts": 0.6,      ## how much explosions near the camera upset it
	&"camera_sway": 0.2,      ## from 0 to 1, only while the feed is on; see CameraSway
	&"feed_readout": true,    ## the recording lamp, clock and heading in the picture
	&"feed_over_interface": false,
	&"sound_volume": 0.7,     ## from 0 to 1, of everything; see SoundMixer
	&"sound_music": 0.7,      ## the same, of the music alone
	&"sound_alerts": 1.0,     ## the same, of alerts alone
	&"sound_comms": 0.8,      ## the same, of whoever talks to the player; see CommsVoice
	&"sound_microphone": 0.6, ## how much the drone's microphone does to the sound
	&"sound_crackle": 0.35,   ## from 0 to 1, like the next four; how loud, see Crackle
	&"sound_crackle_often": 0.15,
	&"sound_crackle_fight": 0.1, ## how much more there is while the battle is loud
	&"sound_overdrive": 0.7,  ## how much loud sounds break up
	&"sound_hiss": 0.1,
	&"sound_direct": true,    ## listen to what is selected directly; see BattleSound
	&"aim_tower": 0,          ## a TowerSystem.Aim for new ones, by the id of the type
	&"aim_scatter_tower": 0,
	&"aim_mortar": 0,
	&"aim_gazer": 0,
	&"full_screen": false,
	&"interface_size": 1.0,   ## of everything drawn over the world; smaller shows more of it
	&"edge_panning": true,
	&"pan_speed": 1.0,        ## times the speed of the camera
	&"autosave": true,        ## every few minutes of play; see main.gd
	&"check_updates": true,   ## see Updates
	&"show_performance": false,
	&"record_performance": true, ## see Telemetry
	&"record_fights": true,   ## see FightRecorder
}

## Told about explosions by main.gd.
var feed: DroneFeed = null

var _values: Dictionary = DEFAULTS.duplicate()
var _is_saved: bool = true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load()
	# Leave the window alone unless asked, because it may have been started in another way.
	if is_on(&"full_screen"):
		_apply_window()
	_apply_size()
	get_tree().root.size_changed.connect(_apply_size)
	feed = DroneFeed.new()
	add_child(feed)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_EXIT_TREE:
		save()


func is_on(id: StringName) -> bool:
	return _values[id]


func amount(id: StringName) -> float:
	return _values[id]


## The number of what is picked, for a setting with a list of choices.
func choice(id: StringName) -> int:
	return _values[id]


## Takes effect at once. Call save when the player is done.
func change(id: StringName, value: Variant) -> void:
	if _values[id] == value:
		return
	_values[id] = value
	_is_saved = false
	if id == &"full_screen":
		_apply_window()
	elif id == &"interface_size":
		_apply_size()
	changed.emit()


func reset() -> void:
	for id: StringName in DEFAULTS:
		change(id, DEFAULTS[id])


func save() -> void:
	if _is_saved:
		return
	var file := ConfigFile.new()
	# Only what the player changed, so that better defaults reach everybody else.
	for id: StringName in _values:
		if _values[id] != DEFAULTS[id]:
			file.set_value(SECTION, id, _values[id])
	var problem := file.save(PATH)
	if problem == OK:
		_is_saved = true
	else:
		push_warning("The settings could not be saved: %s" % error_string(problem))


## What is missing, or not what it should be, stays at its default.
func _load() -> void:
	var file := ConfigFile.new()
	if file.load(PATH) != OK:
		return
	for id: StringName in DEFAULTS:
		var value: Variant = file.get_value(SECTION, id, DEFAULTS[id])
		if typeof(value) == typeof(DEFAULTS[id]):
			_values[id] = value


func _apply_window() -> void:
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if is_on(&"full_screen")
		else DisplayServer.WINDOW_MODE_WINDOWED)


## Everything grows with the height of the window. If it is much wider than high, only up to
## what it is with 1080 lines, so that the extra room goes to the map.
func _apply_size() -> void:
	var root := get_tree().root
	var factor := amount(&"interface_size")
	if root.size.x > root.size.y * HUD.WIDE_ASPECT:
		factor *= clampf(WIDE_LINES / root.size.y, SMALLEST_WIDE, 1.0)
	factor = clampf(factor, 0.5, 1.0)
	if not is_equal_approx(root.content_scale_factor, factor):
		root.content_scale_factor = factor


## Windows over the game keep their keys to themselves, so this only hears the rest.
func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_F3:
			change(&"feed_on", not is_on(&"feed_on"))
			save()
		KEY_F4:
			if key.alt_pressed:
				return   # that closes the window
			change(&"show_performance", not is_on(&"show_performance"))
			save()
		KEY_F10:
			SettingsWindow.open(get_tree())
		_:
			return
	get_viewport().set_input_as_handled()
