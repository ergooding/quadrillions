## HUD — built entirely in code, attached as a child of main scene's CanvasLayer.
## Shows: Supply counter (top-left), four build buttons (bottom-center),
## hint text (bottom-left), and hover-delete hint when over a removable building.
## Phase 3 additions: wave status (top-center), alive/killed counter (top-right),
## Town Hall HP bar label (under wave label).
class_name HUD
extends CanvasLayer

## Emitted when the player clicks a build button.
signal build_requested(data: BuildingData)

var _supply_label: Label = null
var _hint_label: Label = null
var _build_buttons: Array[Button] = []
var _building_types: Array[BuildingData] = []

# Tracks which button index is "active" (currently selected).
var _active_index: int = -1

# ---------------------------------------------------------------------------
# Phase 3 wave / combat HUD nodes
# ---------------------------------------------------------------------------

## Top-center wave status label.
var _wave_label: Label = null

## Top-center Town Hall HP label (just below wave label).
var _townhall_hp_label: Label = null

## Top-right alive/killed counter label.
var _unit_counter_label: Label = null

## Shown under the Town Hall HP while time is stopped.
var _paused_label: Label = null

## Reference to HordeManager, set by main.gd via setup_horde_refs().
var _horde_manager: HordeManager = null

## Reference to WaveSpawner, set via setup_horde_refs().
var _wave_spawner: WaveSpawner = null

## Reference to Town Hall node, set via setup_horde_refs().
var _town_hall_node: Node3D = null

## Max HP of Town Hall (cached from BuildingData).
var _town_hall_max_hp: float = 250.0

## Cumulative kill count; incremented by _on_unit_killed().
var _kill_count: int = 0

## Poll timer — updates alive/killed and wave countdown at ~4 Hz.
var _poll_timer: Timer = null


func _ready() -> void:
	# Supply label — top-left.
	_supply_label = Label.new()
	_supply_label.position = Vector2(12.0, 10.0)
	_supply_label.add_theme_font_size_override("font_size", 20)
	_supply_label.text = "Supply: 20"
	add_child(_supply_label)

	# Hint label — bottom-left.
	_hint_label = Label.new()
	_hint_label.anchor_top = 1.0
	_hint_label.anchor_bottom = 1.0
	# Offsets are relative to the anchor line. Setting Control.position here
	# would be parent-relative and put the label off-screen above the viewport.
	_hint_label.offset_left = 12.0
	_hint_label.offset_top = -60.0
	_hint_label.offset_bottom = -34.0
	_hint_label.add_theme_font_size_override("font_size", 14)
	_hint_label.text = "Select a building to place. [N] toggle navmesh debug."
	add_child(_hint_label)

	# Camera controls — bottom-left, above the hint.
	var camera_label := Label.new()
	camera_label.anchor_top = 1.0
	camera_label.anchor_bottom = 1.0
	camera_label.offset_left = 12.0
	camera_label.offset_top = -108.0
	camera_label.offset_bottom = -82.0
	camera_label.add_theme_font_size_override("font_size", 14)
	camera_label.modulate.a = 0.7
	camera_label.text = "Camera: [WASD] move  [Q/E] rotate  [R/F] tilt  [Scroll] zoom  [Middle-drag] look around"
	add_child(camera_label)

	# Wave label — top-center.
	_wave_label = Label.new()
	_wave_label.anchor_left = 0.5
	_wave_label.anchor_right = 0.5
	_wave_label.offset_left = -200.0
	_wave_label.offset_right = 200.0
	_wave_label.offset_top = 10.0
	_wave_label.offset_bottom = 40.0
	_wave_label.custom_minimum_size = Vector2(400.0, 30.0)
	_wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wave_label.add_theme_font_size_override("font_size", 20)
	_wave_label.text = ""
	add_child(_wave_label)

	# Town Hall HP label — top-center, just below wave label.
	_townhall_hp_label = Label.new()
	_townhall_hp_label.anchor_left = 0.5
	_townhall_hp_label.anchor_right = 0.5
	_townhall_hp_label.offset_left = -200.0
	_townhall_hp_label.offset_right = 200.0
	_townhall_hp_label.offset_top = 40.0
	_townhall_hp_label.offset_bottom = 64.0
	_townhall_hp_label.custom_minimum_size = Vector2(400.0, 24.0)
	_townhall_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_townhall_hp_label.add_theme_font_size_override("font_size", 14)
	_townhall_hp_label.text = ""
	add_child(_townhall_hp_label)

	# Paused label — top-center, below the Town Hall HP label.
	_paused_label = Label.new()
	_paused_label.anchor_left = 0.5
	_paused_label.anchor_right = 0.5
	_paused_label.offset_left = -200.0
	_paused_label.offset_right = 200.0
	_paused_label.offset_top = 70.0
	_paused_label.offset_bottom = 104.0
	_paused_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_paused_label.add_theme_font_size_override("font_size", 24)
	_paused_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3, 1.0))
	_paused_label.text = "PAUSED  [Space] to resume"
	_paused_label.visible = false
	add_child(_paused_label)

	# Unit counter label — top-right.
	_unit_counter_label = Label.new()
	_unit_counter_label.anchor_left = 1.0
	_unit_counter_label.anchor_right = 1.0
	_unit_counter_label.offset_left = -220.0
	_unit_counter_label.offset_right = -10.0
	_unit_counter_label.offset_top = 10.0
	_unit_counter_label.offset_bottom = 40.0
	_unit_counter_label.custom_minimum_size = Vector2(210.0, 30.0)
	_unit_counter_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_unit_counter_label.add_theme_font_size_override("font_size", 18)
	_unit_counter_label.text = "Alive: 0   Killed: 0"
	add_child(_unit_counter_label)

	# Poll timer: updates wave countdown + alive count at ~4 Hz.
	_poll_timer = Timer.new()
	_poll_timer.wait_time = 0.25
	_poll_timer.autostart = false   # started by setup_horde_refs() once refs exist
	_poll_timer.timeout.connect(_on_poll_timer)
	add_child(_poll_timer)

	Economy.supply_changed.connect(_on_supply_changed)
	BuildGrid.building_damaged.connect(_on_building_damaged)


## Call from main.gd after loading building data.
func setup_buttons(types: Array[BuildingData]) -> void:
	_building_types = types

	var viewport_size := get_viewport().get_visible_rect().size
	var btn_w: float = 130.0
	var btn_h: float = 56.0
	var gap: float = 8.0
	var total_w: float = types.size() * btn_w + (types.size() - 1) * gap
	var start_x: float = (viewport_size.x - total_w) * 0.5
	var y: float = viewport_size.y - btn_h - 12.0

	for i: int in range(types.size()):
		var data: BuildingData = types[i]
		var btn := Button.new()
		btn.text = "[%d] %s\n(Cost: %d)" % [i + 1, data.display_name, data.cost]
		btn.position = Vector2(start_x + i * (btn_w + gap), y)
		btn.custom_minimum_size = Vector2(btn_w, btn_h)
		# Without this a clicked button keeps focus and Space presses it again
		# instead of toggling pause.
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(_on_build_button_pressed.bind(i))
		_build_buttons.append(btn)
		add_child(btn)

	_refresh_affordability()


## Highlight the active button, clear others.
func set_active_button(index: int) -> void:
	_active_index = index
	for i: int in range(_build_buttons.size()):
		_build_buttons[i].button_pressed = (i == index)


## Clear active button state (placement cancelled).
func clear_active_button() -> void:
	_active_index = -1
	for btn: Button in _build_buttons:
		btn.button_pressed = false


## Update hint text (e.g. "Placing Wall", "Hover + [Del] to remove").
func set_hint(text: String) -> void:
	_hint_label.text = text


## Show or hide the paused label.
func set_paused(paused: bool) -> void:
	_paused_label.visible = paused


func _on_supply_changed(new_amount: int) -> void:
	_supply_label.text = "Supply: %d" % new_amount
	_refresh_affordability()


func _refresh_affordability() -> void:
	for i: int in range(_build_buttons.size()):
		if i >= _building_types.size():
			break
		var data: BuildingData = _building_types[i]
		# Town Hall is index 0 — always disabled after initial placement check
		# (main.gd handles the unique constraint; we just disable by cost).
		_build_buttons[i].disabled = Economy.supply < data.cost


func _on_build_button_pressed(index: int) -> void:
	build_requested.emit(_building_types[index])


# ---------------------------------------------------------------------------
# Phase 3 public setup
# ---------------------------------------------------------------------------

## Called by main.gd after HordeManager, WaveSpawner, and Town Hall are ready.
## data is the BuildingData for the town hall (for max_health).
func setup_horde_refs(
		horde_mgr: HordeManager,
		spawner: WaveSpawner,
		th_node: Node3D,
		th_data: BuildingData) -> void:
	_horde_manager = horde_mgr
	_wave_spawner = spawner
	_town_hall_node = th_node
	_town_hall_max_hp = th_data.max_health
	# Connect kill counter signal.
	_horde_manager.unit_killed.connect(_on_unit_killed)
	# Set initial Town Hall HP display immediately.
	var th_hp: float = BuildGrid.get_health(th_node)
	if th_hp >= 0.0:
		_townhall_hp_label.text = "Town Hall: %.0f / %.0f" % [th_hp, _town_hall_max_hp]
	# Start polling timer now that refs are set.
	_poll_timer.start()
	# Immediate refresh.
	_on_poll_timer()


# ---------------------------------------------------------------------------
# Phase 3 signal handlers
# ---------------------------------------------------------------------------

func _on_unit_killed() -> void:
	_kill_count += 1
	# Update counter immediately on every kill (not just poll tick).
	var alive: int = 0
	if _horde_manager != null:
		alive = _horde_manager.alive_count()
	_unit_counter_label.text = "Alive: %d   Killed: %d" % [alive, _kill_count]


func _on_building_damaged(building_node: Node3D, current_hp: float) -> void:
	# Only update the Town Hall HP label.
	if building_node != _town_hall_node:
		return
	_townhall_hp_label.text = "Town Hall: %.0f / %.0f" % [current_hp, _town_hall_max_hp]


func _on_poll_timer() -> void:
	# Update alive/killed counter.
	var alive: int = 0
	if _horde_manager != null:
		alive = _horde_manager.alive_count()
	_unit_counter_label.text = "Alive: %d   Killed: %d" % [alive, _kill_count]

	# Update Town Hall HP (also refreshed via building_damaged signal, but
	# polling catches the initial state and any corner cases).
	if _town_hall_node != null and is_instance_valid(_town_hall_node):
		var hp: float = BuildGrid.get_health(_town_hall_node)
		if hp >= 0.0:
			_townhall_hp_label.text = "Town Hall: %.0f / %.0f" % [hp, _town_hall_max_hp]

	# Update wave label.
	if _wave_spawner == null:
		return

	if _wave_spawner.is_done():
		_wave_label.text = "FINAL WAVE"
		return

	var ttw: float = _wave_spawner.time_to_next_wave()
	var wave_num: int = _wave_spawner.current_wave_index() + 1

	if ttw >= 0.0:
		# Waiting for next wave — show countdown.
		var secs: int = int(ceil(ttw))
		var mm: int = secs / 60
		var ss: int = secs % 60
		var is_final_incoming: bool = (wave_num > _wave_spawner.wave_count() - 1)
		if is_final_incoming:
			_wave_label.text = "FINAL WAVE in %02d:%02d" % [mm, ss]
		else:
			_wave_label.text = "Wave %d in %02d:%02d" % [wave_num, mm, ss]
	else:
		# Actively spawning (state 2).
		var size: int = _wave_spawner.current_wave_size()
		# current_wave_index() during state 2 is the wave being spawned (0-based).
		var spawning_wave_num: int = _wave_spawner.current_wave_index() + 1
		var is_final_spawning: bool = (spawning_wave_num >= _wave_spawner.wave_count())
		if is_final_spawning:
			_wave_label.text = "FINAL WAVE — %d zombies incoming" % size
		else:
			_wave_label.text = "Wave %d — %d zombies incoming" % [spawning_wave_num, size]
