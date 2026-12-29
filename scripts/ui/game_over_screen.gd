## GameOverScreen — full-screen win/defeat overlay.
## Created by main.gd as a CanvasLayer child. Hidden until triggered.
## On show: pauses the game tree. The overlay itself runs while paused.
## Starting over and going to the menu or the sector are up to GameRun.
class_name GameOverScreen
extends CanvasLayer

## Rows start here, below the result, and are this far apart.
const ROWS_TOP: float = 156.0
const ROW_HEIGHT: float = 22.0
const INSET: float = 40.0
## Where the values start, and the columns of the table of settlements.
const VALUE_X: float = 220.0
const COLUMNS: Array[float] = [INSET, VALUE_X, 330.0, 460.0]
## What the buttons and the edge take below the rows.
const FOOT: float = 92.0

# ---------------------------------------------------------------------------
# UI nodes created in _ready()
# ---------------------------------------------------------------------------

var _plate: FramedPanel = null
var _next_y: float = ROWS_TOP
var _dim_rect: ColorRect = null
var _title_label: Label = null
var _subtitle_label: Label = null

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
	plate.screens = [Rect2(16.0, 16.0, -16.0, -80.0)]
	add_child(plate)
	_plate = plate

	# Title label ("VICTORY" / "DEFEAT").
	_title_label = UiArt.label("", UiArt.TEXT, 6)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.anchor_right = 1.0
	_title_label.offset_top = 30.0
	plate.add_child(_title_label)

	# Subtitle line: what was done, or not, and by which wave.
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
	button.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	button.offset_left = x
	button.offset_right = x + width
	button.offset_top = -66.0
	button.offset_bottom = -20.0
	button.pressed.connect(action)
	plate.add_child(button)


# ---------------------------------------------------------------------------
# Public API
# ---------------------------------------------------------------------------

## Show how the run ended. wave counts from 1, and played is how long it took in seconds.
func show_result(
		is_won: bool, setup: RunSetup, wave: int, stats: RunStats, played: float) -> void:
	_title_label.text = "VICTORY" if is_won else "DEFEAT"
	if setup.is_expedition:
		_title_label.text = ("DEFENDED" if setup.is_defense else "CAPTURED") if is_won else "LOST"
	_title_label.add_theme_color_override("font_color", UiArt.GREEN if is_won else UiArt.RED)
	_subtitle_label.text = "%s by wave %d." % [
		"%s done" % setup.mission.display_name if is_won else "The Town Hall fell", wave
	]
	_add_row(["Mission time", _time_of(played)])
	if setup.mission.mode.has_fog:
		_add_row(["First contact", _time_of(stats.first_contact())])
	_add_row(["Units trained", str(stats.trained)])
	_add_row(["Units lost", str(stats.lost)])
	_add_row(["Natives killed", str(stats.kills)])
	_add_settlements(stats, setup.mission.mode.has_fog)
	_plate.offset_top = -(_next_y + FOOT) * 0.5
	_plate.offset_bottom = (_next_y + FOOT) * 0.5
	_show_overlay()


## Every settlement of the map: when it was found and destroyed, and how long that took. Where
## the player knew them all from the start, only when it was destroyed.
func _add_settlements(stats: RunStats, had_to_be_found: bool) -> void:
	var settlements := Terrain.map.settlements
	if settlements.is_empty():
		return
	_next_y += ROW_HEIGHT * 0.5
	_add_row(
		["Settlements", "Found", "Destroyed", "Took"] if had_to_be_found
		else ["Settlements", "Destroyed"], UiArt.GOLD, UiArt.GOLD)
	var order := stats.in_order(settlements.size())
	for i: int in range(order.size()):
		# Whole seconds, so that the row adds up.
		var found := floorf(stats.found.get(order[i], -1.0))
		var destroyed := floorf(stats.destroyed.get(order[i], -1.0))
		var settlement: Settlement = settlements[order[i]]
		var row := ["No. %d" % (i + 1)]
		if had_to_be_found:
			row.append(_time_of(found, settlement.is_revealed))
		row.append(_time_of(destroyed, settlement.is_destroyed))
		if had_to_be_found:
			row.append(_time_of(destroyed - found if found >= 0.0 and destroyed >= 0.0 else -1.0))
		_add_row(row)


func _add_row(texts: Array, title_color: Color = UiArt.TEXT_DIM, color: Color = UiArt.TEXT) -> void:
	for i: int in range(texts.size()):
		var label := UiArt.label(texts[i], title_color if i == 0 else color)
		label.position = Vector2(COLUMNS[i], _next_y)
		_plate.add_child(label)
	_next_y += ROW_HEIGHT


## A time, or a dash for what never happened. Games saved by older versions may not know when
## something did.
static func _time_of(time: float, has_happened: bool = false) -> String:
	if time < 0.0:
		return "?" if has_happened else "-"
	return HUD.clock(floorf(time))


func _show_overlay() -> void:
	visible = true
	get_tree().paused = true
