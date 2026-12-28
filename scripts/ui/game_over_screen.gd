## GameOverScreen — full-screen win/defeat overlay.
## Created by main.gd as a CanvasLayer child. Hidden until triggered.
## On show: pauses the game tree. The overlay itself runs while paused.
## Starting over and going to the menu or the sector are up to GameRun.
class_name GameOverScreen
extends CanvasLayer

# ---------------------------------------------------------------------------
# UI nodes created in _ready()
# ---------------------------------------------------------------------------

var _dim_rect: ColorRect = null
var _title_label: Label = null
var _subtitle_label: Label = null

# ---------------------------------------------------------------------------
# State
# ---------------------------------------------------------------------------

## Cumulative kill count, incremented by main.gd via record_kill().
var _kills: int = 0


# ---------------------------------------------------------------------------
# Lifecycle
# ---------------------------------------------------------------------------

func _ready() -> void:
	# The overlay itself (and all children) must keep processing while paused
	# so button clicks and label rendering still work.
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	visible = false

	# --- Full-screen dim ---
	_dim_rect = ColorRect.new()
	_dim_rect.color = Color(0.0, 0.0, 0.0, 0.65)
	_dim_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_dim_rect)

	# --- Centered plate ---
	var plate := FramedPanel.new()
	plate.set_anchors_preset(Control.PRESET_CENTER)
	plate.offset_left = -290.0
	plate.offset_right = 290.0
	plate.offset_top = -120.0
	plate.offset_bottom = 120.0
	plate.screens = [Rect2(16.0, 16.0, -16.0, -80.0)]
	add_child(plate)

	# Title label ("VICTORY" / "DEFEAT").
	_title_label = UiArt.label("", UiArt.TEXT, 6)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.anchor_right = 1.0
	_title_label.offset_top = 30.0
	plate.add_child(_title_label)

	# Subtitle line (waves + kills).
	_subtitle_label = UiArt.label()
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.anchor_right = 1.0
	_subtitle_label.offset_top = 116.0
	plate.add_child(_subtitle_label)

	var load_game := func() -> void: SavesWindow.open(get_tree())
	if GameRun.setup.is_expedition:
		_add_button(plate, "Load game", 55.0, load_game, 230.0)
		_add_button(plate, "Back to the sector", 295.0, func() -> void:
			GameRun.open_sector(get_tree()), 230.0)
		return
	_add_button(plate, "New map", 16.0, func() -> void: GameRun.restart(get_tree(), 0), 112.0)
	_add_button(plate, "Same map again", 134.0, func() -> void:
		GameRun.restart(get_tree(), Terrain.map.run_seed), 166.0)
	_add_button(plate, "Load game", 306.0, load_game, 128.0)
	_add_button(plate, "Main menu", 440.0, func() -> void: GameRun.open_menu(get_tree()), 124.0)


func _add_button(plate: Control, text: String, x: float, action: Callable, width: float = 170.0) -> void:
	var button := ConsoleButton.new()
	button.text = text
	button.position = Vector2(x, 174.0)
	button.size = Vector2(width, 46.0)
	button.pressed.connect(action)
	plate.add_child(button)


# ---------------------------------------------------------------------------
# Public API
# ---------------------------------------------------------------------------

## Called by main.gd to increment the displayed kill counter.
func record_kill() -> void:
	_kills += 1


func kills() -> int:
	return _kills


func set_kills(kills_so_far: int) -> void:
	_kills = kills_so_far


## Show how the run ended. wave counts from 1.
func show_result(is_won: bool, setup: RunSetup, wave: int) -> void:
	_title_label.text = "VICTORY" if is_won else "DEFEAT"
	if setup.is_expedition:
		_title_label.text = ("DEFENDED" if setup.is_defense else "CAPTURED") if is_won else "LOST"
	_title_label.add_theme_color_override("font_color", UiArt.GREEN if is_won else UiArt.RED)
	_subtitle_label.text = "%s by wave %d. %d natives killed." % [
		"%s done" % setup.mission.display_name if is_won else "The Town Hall fell", wave, _kills
	]
	_show_overlay()


func _show_overlay() -> void:
	visible = true
	get_tree().paused = true
