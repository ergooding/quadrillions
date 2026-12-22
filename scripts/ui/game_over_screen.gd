## GameOverScreen — full-screen win/defeat overlay.
## Created by main.gd as a CanvasLayer child. Hidden until triggered.
## On show: pauses the game tree. The overlay itself runs while paused.
## Restart: resets all three autoloads then calls reload_current_scene().
class_name GameOverScreen
extends CanvasLayer

# ---------------------------------------------------------------------------
# UI nodes created in _ready()
# ---------------------------------------------------------------------------

var _dim_rect: ColorRect = null
var _title_label: Label = null
var _subtitle_label: Label = null
var _restart_button: ConsoleButton = null

# ---------------------------------------------------------------------------
# State
# ---------------------------------------------------------------------------

## Cumulative kill count, incremented by main.gd via record_kill().
var _kills: int = 0

## Wave index when the game ended (0-based; stored for subtitle).
var _final_wave_index: int = 0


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
	plate.offset_left = -260.0
	plate.offset_right = 260.0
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

	# Restart button.
	_restart_button = ConsoleButton.new()
	_restart_button.text = "Restart"
	_restart_button.position = Vector2(180.0, 174.0)
	_restart_button.size = Vector2(160.0, 46.0)
	_restart_button.pressed.connect(_on_restart_pressed)
	plate.add_child(_restart_button)


# ---------------------------------------------------------------------------
# Public API
# ---------------------------------------------------------------------------

## Called by main.gd to increment the displayed kill counter.
func record_kill() -> void:
	_kills += 1


## Show the victory screen. wave_index is 0-based.
func show_victory(wave_index: int) -> void:
	_final_wave_index = wave_index
	_title_label.text = "VICTORY"
	_title_label.add_theme_color_override("font_color", UiArt.GREEN)
	_subtitle_label.text = "Survived %d waves. %d zombies killed." % [wave_index + 1, _kills]
	_show_overlay()


## Show the defeat screen. wave_index is 0-based.
func show_defeat(wave_index: int) -> void:
	_final_wave_index = wave_index
	_title_label.text = "DEFEAT"
	_title_label.add_theme_color_override("font_color", UiArt.RED)
	_subtitle_label.text = "Fell on wave %d. %d zombies killed." % [wave_index + 1, _kills]
	_show_overlay()


# ---------------------------------------------------------------------------
# Internals
# ---------------------------------------------------------------------------

func _show_overlay() -> void:
	visible = true
	get_tree().paused = true


func _on_restart_pressed() -> void:
	# Reset all three autoloads that survive scene reload.
	# This clears stale occupancy, health dicts, gatherer timers, supply,
	# and nav_region references before the fresh scene initialises them.
	Economy.reset()
	BuildGrid.reset()
	NavManager.reset()

	# Unpause BEFORE reload so the new scene starts unpaused.
	get_tree().paused = false

	get_tree().reload_current_scene()
