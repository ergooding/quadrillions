## HUD — the in-game interface, laid out like a classic 90s RTS: resources along
## the top, and a console along the bottom with the minimap, the selected thing
## and a grid of command buttons. Built entirely in code.
## It only shows state and emits requests; main.gd decides what they do.
class_name HUD
extends CanvasLayer

signal build_requested(data: BuildingData)
signal demolish_requested
signal cancel_requested
signal pause_requested
## The player pointed at a spot on the minimap.
signal location_picked(world_pos: Vector3)

const TOP_HEIGHT: float = 34.0
const MINIMAP_SIZE: float = 192.0
const MARGIN: float = 14.0
const SIDE_HEIGHT: float = MINIMAP_SIZE + MARGIN * 2.0
const CENTER_HEIGHT: float = 160.0
const BUTTON_SIZE := Vector2(68.0, 60.0)
const BUTTON_GAP: float = 4.0
const COLUMNS: int = 3
const ROWS: int = 3
const CARD_WIDTH: float = BUTTON_SIZE.x * COLUMNS + BUTTON_GAP * (COLUMNS - 1) + MARGIN * 2.0
const PORTRAIT_SIZE := Vector2(120.0, 132.0)

## Seconds a message stays before fading out.
const MESSAGE_TIME: float = 5.0
## Shortest time between two warnings that a building is under attack.
const ATTACK_WARNING_INTERVAL: float = 8.0

# Injected by main.gd before the refs are used. See setup().
var _camera_rig: CameraRig = null
var _placer: BuildingPlacer = null
var _selection: Selection = null
var _horde_manager: HordeManager = null
var _wave_spawner: WaveSpawner = null
var _town_hall: Node3D = null
var _town_hall_max_hp: float = 1.0

var _root: Control = null
var _minimap: Minimap = null
var _portrait: Portrait = null

var _supply_label: Label = null
var _wave_label: Label = null
var _enemies_label: Label = null
var _town_hall_bar: Control = null
var _paused_label: Label = null
var _message_label: Label = null

var _name_label: Label = null
var _health_bar: Control = null
var _health_label: Label = null
var _stats_label: Label = null
var _description_label: Label = null
var _help: Control = null

var _build_buttons: Dictionary = {}   # BuildingData -> ConsoleButton
var _demolish_button: ConsoleButton = null
var _cancel_button: ConsoleButton = null
var _pause_button: ConsoleButton = null
var _tooltip: FramedPanel = null
var _tooltip_title: Label = null
var _tooltip_key: Label = null
var _tooltip_body: Label = null

var _kill_count: int = 0
var _message_left: float = 0.0
var _attack_warning_left: float = 0.0
var _shown_health: float = 1.0        # fraction, for the selected thing
var _town_hall_health: float = 1.0    # fraction


func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_build_top_bar()
	_build_minimap_panel()
	_build_info_panel()
	_build_command_panel()
	_build_messages()
	_build_tooltip()

	Economy.supply_changed.connect(_on_supply_changed)
	BuildGrid.building_damaged.connect(_on_building_damaged)
	BuildGrid.building_destroyed.connect(_on_building_destroyed)
	_on_supply_changed(Economy.supply)


## Height of the strip along the top and of the console along the bottom that
## cover the map, in interface units.
static func covered_top() -> float:
	return TOP_HEIGHT


static func covered_bottom() -> float:
	return CENTER_HEIGHT


## Add a command button for each building the player can place.
func setup_buttons(types: Array[BuildingData]) -> void:
	for i: int in range(types.size()):
		var data := types[i]
		var button := _add_command(i, UiArt.icon(data.id, data.color), data.hotkey)
		button.pressed.connect(func() -> void: build_requested.emit(data))
		var keys := "[%s] or [%d]" % [data.hotkey, i + 1] if data.hotkey != "" else "[%d]" % (i + 1)
		_attach_tooltip(button, "Build %s" % data.display_name, keys, func() -> String:
			return "Costs %d supply. %s" % [data.cost, data.description])
		_build_buttons[data] = button
	_refresh_affordability()


## Connect the interface to the running game. Call once everything exists.
func setup(
		camera_rig: CameraRig,
		placer: BuildingPlacer,
		selection: Selection,
		horde_manager: HordeManager,
		town_hall: Node3D) -> void:
	_camera_rig = camera_rig
	_placer = placer
	_selection = selection
	_horde_manager = horde_manager
	_wave_spawner = horde_manager.get_wave_spawner()
	_town_hall = town_hall
	if town_hall != null:
		_town_hall_max_hp = (town_hall.get_meta("building_data") as BuildingData).max_health
	_horde_manager.unit_killed.connect(func() -> void: _kill_count += 1)
	_minimap.camera = camera_rig.get_camera()
	_minimap.buildings_parent = placer.buildings_parent
	_minimap.horde_manager = horde_manager


## Show a message above the console. Sticky messages stay until replaced.
func show_message(text: String, color: Color = UiArt.GOLD, sticky: bool = false) -> void:
	_message_label.text = text
	_message_label.add_theme_color_override("font_color", color)
	_message_label.modulate.a = 1.0
	_message_left = INF if sticky else MESSAGE_TIME


func clear_message() -> void:
	_message_left = 0.0


func set_paused(paused: bool) -> void:
	_paused_label.visible = paused
	_pause_button.icon = UiArt.icon("resume" if paused else "pause")
	_pause_button.active = paused


# ---------------------------------------------------------------------------
# Construction
# ---------------------------------------------------------------------------

func _build_top_bar() -> void:
	var bar := FramedPanel.new()
	bar.rivets = false
	bar.anchor_right = 1.0
	bar.offset_bottom = TOP_HEIGHT
	_root.add_child(bar)

	var supply_icon := TextureRect.new()
	supply_icon.texture = UiArt.icon("supply")
	supply_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	supply_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	supply_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	supply_icon.size = UiArt.ICON_SIZE
	supply_icon.position = Vector2(14.0, 5.0)
	bar.add_child(supply_icon)
	_supply_label = UiArt.label("", UiArt.TEXT)
	_supply_label.position = Vector2(44.0, 7.0)
	bar.add_child(_supply_label)

	_enemies_label = UiArt.label("", UiArt.TEXT)
	_enemies_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_enemies_label.anchor_left = 1.0
	_enemies_label.anchor_right = 1.0
	_enemies_label.offset_left = -420.0
	_enemies_label.offset_right = -16.0
	_enemies_label.offset_top = 7.0
	bar.add_child(_enemies_label)

	# Hanging plate with the wave timer and the Town Hall's health.
	var plate := FramedPanel.new()
	plate.anchor_left = 0.5
	plate.anchor_right = 0.5
	plate.offset_left = -170.0
	plate.offset_right = 170.0
	plate.offset_bottom = 66.0
	plate.screens = [Rect2(MARGIN, MARGIN, -MARGIN, -MARGIN)]
	_root.add_child(plate)
	_wave_label = UiArt.label("", UiArt.GOLD)
	_wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wave_label.anchor_right = 1.0
	_wave_label.offset_top = 14.0
	plate.add_child(_wave_label)
	var bar_label := UiArt.label("Town Hall", UiArt.TEXT_DIM)
	bar_label.position = Vector2(22.0, 32.0)
	plate.add_child(bar_label)
	_town_hall_bar = _make_health_bar(func() -> float: return _town_hall_health)
	_town_hall_bar.position = Vector2(132.0, 36.0)
	_town_hall_bar.size = Vector2(186.0, 12.0)
	plate.add_child(_town_hall_bar)

	_paused_label = UiArt.label("PAUSED", UiArt.GOLD, 4)
	_paused_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_paused_label.anchor_right = 1.0
	_paused_label.offset_top = 82.0
	_paused_label.visible = false
	_root.add_child(_paused_label)


func _build_minimap_panel() -> void:
	var panel := _add_console_panel(SIDE_HEIGHT)
	panel.offset_right = SIDE_HEIGHT
	panel.screens = [Rect2(MARGIN, MARGIN, MINIMAP_SIZE, MINIMAP_SIZE)]
	_minimap = Minimap.new()
	_minimap.position = Vector2(MARGIN, MARGIN)
	_minimap.size = Vector2(MINIMAP_SIZE, MINIMAP_SIZE)
	_minimap.location_picked.connect(func(pos: Vector3) -> void: location_picked.emit(pos))
	panel.add_child(_minimap)


func _build_info_panel() -> void:
	var portrait_space := PORTRAIT_SIZE.x + MARGIN
	var panel := _add_console_panel(CENTER_HEIGHT)
	panel.anchor_right = 1.0
	# Tuck the ends under the taller side panels.
	panel.offset_left = SIDE_HEIGHT - 4.0
	panel.offset_right = -CARD_WIDTH + 4.0
	panel.screens = [Rect2(MARGIN, MARGIN, -portrait_space - MARGIN, -MARGIN)]
	_root.move_child(panel, 0)

	var screen := Control.new()
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.clip_contents = true
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.offset_left = MARGIN
	screen.offset_top = MARGIN
	screen.offset_right = -portrait_space - MARGIN
	screen.offset_bottom = -MARGIN
	panel.add_child(screen)

	_name_label = UiArt.label("", UiArt.TEXT, 3)
	_name_label.position = Vector2(14.0, 8.0)
	screen.add_child(_name_label)
	_health_bar = _make_health_bar(func() -> float: return _shown_health)
	_health_bar.position = Vector2(14.0, 46.0)
	_health_bar.size = Vector2(170.0, 14.0)
	screen.add_child(_health_bar)
	_health_label = UiArt.label()
	_health_label.position = Vector2(194.0, 42.0)
	screen.add_child(_health_label)
	_stats_label = UiArt.label("", UiArt.GOLD)
	_stats_label.position = Vector2(14.0, 68.0)
	screen.add_child(_stats_label)
	_description_label = UiArt.label("", UiArt.TEXT_DIM)
	_description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description_label.anchor_right = 1.0
	_description_label.offset_left = 14.0
	_description_label.offset_right = -10.0
	screen.add_child(_description_label)

	_help = Control.new()
	_help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(_help)
	var controls: Array[PackedStringArray] = [
		["Click", "select"], ["WASD", "move"], ["Q E", "rotate"],
		["R F", "tilt"], ["Scroll", "zoom"], ["Middle-drag", "look around"],
		["Space", "pause and plan"], ["Delete", "demolish"],
	]
	for i: int in range(controls.size()):
		var at := Vector2(14.0 + (i / 4) * 230.0, 14.0 + (i % 4) * 27.0)
		var key := UiArt.label(controls[i][0], UiArt.GOLD)
		key.position = at
		_help.add_child(key)
		var action := UiArt.label(controls[i][1], UiArt.TEXT_DIM)
		action.position = at + Vector2(82.0 if i < 4 else 134.0, 0.0)
		_help.add_child(action)

	_portrait = Portrait.new()
	_portrait.size = PORTRAIT_SIZE
	_portrait.anchor_left = 1.0
	_portrait.anchor_right = 1.0
	_portrait.offset_left = -portrait_space
	_portrait.offset_right = -MARGIN
	_portrait.offset_top = MARGIN
	_portrait.offset_bottom = MARGIN + PORTRAIT_SIZE.y
	panel.add_child(_portrait)


func _build_command_panel() -> void:
	var panel := _add_console_panel(SIDE_HEIGHT)
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -CARD_WIDTH
	panel.screens = [Rect2(MARGIN, MARGIN, -MARGIN, -MARGIN)]
	panel.name = "Commands"

	_pause_button = _add_command(6, UiArt.icon("pause"), "")
	_pause_button.pressed.connect(func() -> void: pause_requested.emit())
	_attach_tooltip(_pause_button, "Pause", "[Space]", func() -> String:
		return "Stop time. You can still look around and build.")
	_demolish_button = _add_command(7, UiArt.icon("demolish"), "")
	_demolish_button.pressed.connect(func() -> void: demolish_requested.emit())
	_attach_tooltip(_demolish_button, "Demolish", "[Delete]", func() -> String:
		return "Remove the selected building and get its full cost back.")
	_cancel_button = _add_command(8, UiArt.icon("cancel"), "")
	_cancel_button.pressed.connect(func() -> void: cancel_requested.emit())
	_attach_tooltip(_cancel_button, "Cancel", "[Esc]", func() -> String:
		return "Stop building, or clear the selection.")


func _build_messages() -> void:
	_message_label = UiArt.label("", UiArt.GOLD)
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message_label.anchor_right = 1.0
	_message_label.anchor_top = 1.0
	_message_label.anchor_bottom = 1.0
	_message_label.offset_left = SIDE_HEIGHT
	_message_label.offset_right = -CARD_WIDTH
	_message_label.offset_top = -CENTER_HEIGHT - 34.0
	_message_label.offset_bottom = -CENTER_HEIGHT - 10.0
	_root.add_child(_message_label)


func _build_tooltip() -> void:
	_tooltip = FramedPanel.new()
	_tooltip.rivets = false
	_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip.anchor_left = 1.0
	_tooltip.anchor_right = 1.0
	_tooltip.anchor_top = 1.0
	_tooltip.anchor_bottom = 1.0
	_tooltip.offset_left = -330.0
	_tooltip.offset_right = -4.0
	_tooltip.offset_bottom = -SIDE_HEIGHT - 4.0
	_tooltip.offset_top = _tooltip.offset_bottom - 114.0
	_tooltip.screens = [Rect2(MARGIN, MARGIN, -MARGIN, -MARGIN)]
	_tooltip.visible = false
	_root.add_child(_tooltip)

	_tooltip_title = UiArt.label()
	_tooltip_title.position = Vector2(22.0, 18.0)
	_tooltip.add_child(_tooltip_title)
	_tooltip_key = UiArt.label("", UiArt.GOLD)
	_tooltip_key.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_tooltip_key.anchor_right = 1.0
	_tooltip_key.offset_right = -22.0
	_tooltip_key.offset_top = 18.0
	_tooltip.add_child(_tooltip_key)
	_tooltip_body = UiArt.label("", UiArt.TEXT_DIM)
	_tooltip_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tooltip_body.anchor_right = 1.0
	_tooltip_body.offset_left = 22.0
	_tooltip_body.offset_right = -20.0
	_tooltip_body.offset_top = 42.0
	_tooltip.add_child(_tooltip_body)


## A plate standing on the bottom edge of the window.
func _add_console_panel(height: float) -> FramedPanel:
	var panel := FramedPanel.new()
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_top = -height
	_root.add_child(panel)
	return panel


## Put a button in one of the nine command slots, counted from the top left.
func _add_command(slot: int, icon: Texture2D, hotkey: String) -> ConsoleButton:
	var button := ConsoleButton.new()
	button.icon = icon
	button.hotkey = hotkey
	button.size = BUTTON_SIZE
	button.position = Vector2(MARGIN, MARGIN) + Vector2(slot % COLUMNS, slot / COLUMNS) * (
		BUTTON_SIZE + Vector2.ONE * BUTTON_GAP
	)
	_root.get_node("Commands").add_child(button)
	return button


func _attach_tooltip(button: ConsoleButton, title: String, key: String, body: Callable) -> void:
	button.mouse_entered.connect(func() -> void:
		_tooltip_title.text = title
		_tooltip_key.text = key
		_tooltip_body.text = body.call()
		_tooltip.visible = true)
	button.mouse_exited.connect(func() -> void: _tooltip.visible = false)


func _make_health_bar(fraction: Callable) -> Control:
	var bar := Control.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.draw.connect(func() -> void:
		UiArt.draw_health(bar, Rect2(Vector2.ZERO, bar.size), fraction.call()))
	return bar


# ---------------------------------------------------------------------------
# Updates
# ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	_attack_warning_left -= delta
	_message_left -= delta
	if _message_left < 1.0:
		_message_label.modulate.a = maxf(_message_left, 0.0)
	refresh()


## Bring everything shown up to date with the game.
func refresh() -> void:
	if _selection == null:
		return

	var window_height := _root.size.y
	_minimap.view_top = TOP_HEIGHT / window_height
	_minimap.view_bottom = 1.0 - CENTER_HEIGHT / window_height

	_enemies_label.text = "Zombies %d    Killed %d" % [_horde_manager.alive_count(), _kill_count]
	_wave_label.text = _wave_text()
	var town_hall_hp := 0.0
	if is_instance_valid(_town_hall):
		town_hall_hp = maxf(BuildGrid.get_health(_town_hall), 0.0)
	_town_hall_health = town_hall_hp / _town_hall_max_hp
	_town_hall_bar.queue_redraw()

	_refresh_info()
	_refresh_commands()


func _wave_text() -> String:
	if _wave_spawner.is_done():
		return "FINAL WAVE"
	var number := _wave_spawner.current_wave_index() + 1
	var title := "FINAL WAVE" if number >= _wave_spawner.wave_count() else "Wave %d" % number
	var wait := _wave_spawner.time_to_next_wave()
	if wait >= 0.0:
		var seconds := ceili(wait)
		return "%s in %d:%02d" % [title, seconds / 60, seconds % 60]
	return "%s: %d zombies" % [title, _wave_spawner.current_wave_size()]


## Fill the middle screen with the building being placed, or the selection.
func _refresh_info() -> void:
	var placing := _placer.get_active_data()
	var has_subject := true
	if placing != null:
		_show_building_type(placing)
		_health_label.text = "Costs %d supply    Health %s" % [placing.cost, _number(placing.max_health)]
		_health_label.position.x = 14.0
		_health_bar.visible = false
	elif _selection.building != null:
		var data: BuildingData = _selection.building.get_meta("building_data")
		_show_building_type(data)
		_show_health(BuildGrid.get_health(_selection.building), data.max_health)
	elif _selection.unit != null:
		var unit := _selection.unit
		_portrait.show_type(unit.data)
		_name_label.text = unit.data.display_name
		_name_label.add_theme_color_override("font_color", UiArt.RED)
		_show_stats("Damage %s    Speed %.1f" % [_number(unit.data.attack_damage), unit.speed])
		var attacking := unit.state == HordeUnit.State.ATTACKING
		_description_label.text = "Attacking." if attacking else "Heading for the Town Hall."
		_show_health(unit.hp, unit.data.max_health)
	else:
		has_subject = false
		_portrait.show_type(null)

	_help.visible = not has_subject
	for part: Control in [_name_label, _health_label, _stats_label, _description_label]:
		part.visible = has_subject
	if not has_subject:
		_health_bar.visible = false


func _show_building_type(data: BuildingData) -> void:
	_portrait.show_type(data)
	_name_label.text = data.display_name
	_name_label.add_theme_color_override("font_color", UiArt.TEXT)
	_description_label.text = data.description
	var stats := PackedStringArray()
	if data.attack_damage > 0.0:
		stats.append("Damage %s" % _number(data.attack_damage))
		stats.append("Range %s" % _number(data.attack_range))
		stats.append("Fires every %ss" % _number(data.attack_interval))
	if data.generates_supply:
		stats.append("+%d supply every %ss" % [data.supply_per_tick, _number(data.supply_tick_interval)])
	_show_stats("    ".join(stats))


## The description moves up when there are no stats.
func _show_stats(text: String) -> void:
	_stats_label.text = text
	_description_label.offset_top = 68.0 if text == "" else 94.0


func _show_health(hp: float, max_hp: float) -> void:
	_shown_health = hp / max_hp
	_health_label.text = "%d / %d" % [ceili(hp), ceili(max_hp)]
	_health_label.position.x = 194.0
	_health_bar.visible = true
	_health_bar.queue_redraw()


## 4.0 as "4" and 0.8 as "0.8".
func _number(value: float) -> String:
	return str(snappedf(value, 0.1)).trim_suffix(".0")


func _refresh_commands() -> void:
	var placing := _placer.get_active_data()
	for data: BuildingData in _build_buttons:
		var button: ConsoleButton = _build_buttons[data]
		if button.active != (data == placing):
			button.active = data == placing
	var selected := _selection.building
	_demolish_button.visible = (
		placing == null and selected != null
		and not (selected.get_meta("building_data") as BuildingData).unique
	)
	_cancel_button.visible = (
		placing != null or selected != null or _selection.unit != null
	)
	# A button that disappears under the cursor does not report the mouse leaving.
	if _tooltip.visible:
		var hovered := _root.get_viewport().gui_get_hovered_control()
		_tooltip.visible = hovered is ConsoleButton and hovered.is_visible_in_tree()


func _on_supply_changed(amount: int) -> void:
	_supply_label.text = "Supply %d" % amount
	_refresh_affordability()


func _refresh_affordability() -> void:
	for data: BuildingData in _build_buttons:
		var dimmed := Economy.supply < data.cost
		if _build_buttons[data].dimmed != dimmed:
			_build_buttons[data].dimmed = dimmed


func _on_building_damaged(node: Node3D, _hp: float) -> void:
	if _attack_warning_left > 0.0:
		return
	_attack_warning_left = ATTACK_WARNING_INTERVAL
	var data: BuildingData = node.get_meta("building_data")
	_minimap.ping(node.position)
	# Don't cover the instructions while something is being placed.
	if _placer == null or not _placer.is_placing():
		show_message("%s under attack!" % data.display_name, UiArt.RED)


func _on_building_destroyed(node: Node3D, data: BuildingData) -> void:
	_minimap.ping(node.position)
	if _placer == null or not _placer.is_placing():
		show_message("%s destroyed!" % data.display_name, UiArt.RED)
