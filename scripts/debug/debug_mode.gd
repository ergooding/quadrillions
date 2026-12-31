## DebugMode — tools for trying out defenses: place emitters that keep sending
## enemies, and send batches on demand. main.gd adds it if GameRun.is_debug.
##
## The waves are off until the player turns them on, and the Town Hall can't fall. Whatever the
## player builds, upgrades, trains or researches is free, needs nothing first and is done at once,
## unless they turn that off.
class_name DebugMode
extends Node3D

## How close to an emitter a click has to be to remove it, in cells.
const CLICK_REACH: float = 1.0

# Injected by main.gd before add_child.
var camera: Camera3D = null
var placer: BuildingPlacer = null
var hud: HUD = null
var horde_manager: HordeManager = null
var route_preview: RoutePreview = null
var vision: Vision = null
## The systems that make things over time. Each has a finish_all.
var makers: Array[Node] = []
## True if restore follows, so that the waves stay as they were.
var is_loaded: bool = false

## True if everything ordered is finished at once, also while paused.
var is_instant: bool = true

var emitters: Array[EnemyEmitter] = []

var _panel: DebugPanel = null
var _placing: bool = false
## Enemies of batches that were sent while time was stopped.
var _waiting: int = 0
## Rings under the cursor: where an emitter can go, and where it can't.
var _ghost: Node3D = null
var _ghost_blocked: Node3D = null


func _ready() -> void:
	if not is_loaded:
		horde_manager.get_wave_spawner().enabled = false
	BuildGrid.building_damaged.connect(_on_building_damaged)

	_ghost = Selection.make_ring(0.6, 0.08, EnemyEmitter.COLOR)
	_ghost_blocked = Selection.make_ring(0.6, 0.08, Selection.ENEMY_COLOR)
	for ghost: Node3D in [_ghost, _ghost_blocked]:
		ghost.visible = false
		add_child(ghost)

	_panel = DebugPanel.new()
	_panel.enemy_types = horde_manager.enemy_types()
	_panel.place_pressed.connect(_toggle_placing)
	_panel.clear_emitters_pressed.connect(_clear_emitters)
	_panel.batch_pressed.connect(send_batch)
	_panel.waves_pressed.connect(_toggle_waves)
	_panel.instant_pressed.connect(_toggle_instant)
	_panel.free_pressed.connect(func() -> void: set_free(not Economy.is_free))
	_panel.open_pressed.connect(func() -> void: set_open(not Progress.is_open))
	_panel.fog_pressed.connect(_toggle_fog)
	_panel.doctrines_pressed.connect(_open_doctrines)
	_panel.clear_enemies_pressed.connect(horde_manager.clear_units)
	hud.add_panel(_panel)
	set_free(true)
	set_open(true)
	_panel.set_doctrines(doctrines().size())
	_update_preview()


static func rate_text(rate: float) -> String:
	return "%s / s" % str(rate).trim_suffix(".0")


# ---------------------------------------------------------------------------
# Emitters
# ---------------------------------------------------------------------------

## True while clicks on the map place and remove emitters.
func is_placing() -> bool:
	return _placing


func stop_placing() -> void:
	if not _placing:
		return
	_placing = false
	_panel.set_placing(false)
	_ghost.visible = false
	_ghost_blocked.visible = false
	if not placer.is_placing():
		hud.clear_message()


func _toggle_placing() -> void:
	if _placing:
		stop_placing()
		return
	placer.cancel_placement()
	_placing = true
	_panel.set_placing(true)
	hud.show_message(
		"Click to place an emitter, or click one to remove it. Right-click to stop.", UiArt.INK, true
	)


## Place an emitter with the panel's settings. Returns why it can't go there, or "".
func place_emitter(cell: Vector2i) -> String:
	var problem := _problem(cell)
	if problem != "":
		return problem
	_add_emitter(_panel.enemy(), _panel.rate(), cell)
	_update_preview()
	return ""


func _add_emitter(enemy: EnemyData, rate: float, cell: Vector2i) -> void:
	var emitter := EnemyEmitter.new()
	emitter.data = enemy
	emitter.rate = rate
	emitter.cell = cell
	emitter.horde_manager = horde_manager
	emitter.camera = camera
	add_child(emitter)
	emitters.append(emitter)


func remove_emitter(emitter: EnemyEmitter) -> void:
	emitters.erase(emitter)
	emitter.queue_free()
	_update_preview()


func _clear_emitters() -> void:
	for emitter: EnemyEmitter in emitters.duplicate():
		remove_emitter(emitter)


func _problem(cell: Vector2i) -> String:
	if not BuildGrid.contains(cell):
		return "That is off the map."
	if Terrain.is_closed(cell):
		return "Nothing can walk there."
	if Terrain.map.reachable[cell.y * BuildGrid.GRID_SIZE + cell.x] == 0:
		return "There is no way to the Town Hall from there."
	if not BuildGrid.is_free(cell):
		return "A building is in the way."
	return ""


func _emitter_near(at: Vector3) -> EnemyEmitter:
	var found: EnemyEmitter = null
	var nearest := CLICK_REACH
	for emitter: EnemyEmitter in emitters:
		var distance := emitter.position.distance_to(at)
		if distance <= nearest:
			nearest = distance
			found = emitter
	return found


## Show where the enemies will go. Without emitters, batches come from the settlements,
## which the preview shows by itself.
func _update_preview() -> void:
	var starts: Array[Dictionary] = []
	for emitter: EnemyEmitter in emitters:
		starts.append({"enemy": emitter.data, "at": emitter.position})
	route_preview.show_extra_starts(starts)


# ---------------------------------------------------------------------------
# Batches and waves
# ---------------------------------------------------------------------------

## Send enemies at once, divided over the emitters. Without any, they come from the
## settlements of the next wave. While time is stopped, they wait until it goes on.
func send_batch(count: int) -> void:
	if get_tree().paused:
		_waiting += count
		hud.show_message("%d enemies will set out when time goes on." % _waiting)
		return
	var sent := _release(count)
	if sent == count:
		hud.show_message("Sent %d enemies." % sent, UiArt.RED)
	else:
		hud.show_message("Sent %d of %d enemies. The map holds %d at once." % [
			sent, count, HordeManager.MAX_UNITS
		], UiArt.RED)


## Returns how many there was room for.
func _release(count: int) -> int:
	var sent := 0
	var clear := emitters.filter(func(emitter: EnemyEmitter) -> bool: return emitter.is_clear())
	if not clear.is_empty():
		for i: int in range(clear.size()):
			var emitter: EnemyEmitter = clear[i]
			# The first ones take what can't be divided.
			var share := count / clear.size() + (1 if i < count % clear.size() else 0)
			for spot: Vector3 in emitter.spots(share):
				sent += int(horde_manager.spawn(emitter.data, spot))
		return sent
	var senders := horde_manager.get_wave_spawner().current_senders()
	for i: int in range(count if not senders.is_empty() else 0):
		var spot := senders[i % senders.size()].way_out(randf())
		sent += int(horde_manager.spawn(_panel.enemy(), spot))
	return sent


func _toggle_waves() -> void:
	var spawner := horde_manager.get_wave_spawner()
	spawner.enabled = not spawner.enabled
	spawner.make_contact(null)   # whoever turns them on wants to see them
	_panel.set_waves(spawner.enabled)
	_update_preview()


## Settlements that weren't found yet are hidden with it, but their clearings stay.
func _toggle_fog() -> void:
	vision.enabled = not vision.enabled
	_panel.set_fog(vision.enabled)
	_update_preview()


func _toggle_instant() -> void:
	is_instant = not is_instant
	_panel.set_instant(is_instant)


## Whether everything is free, without upkeep or a limit from supplies.
func set_free(on: bool) -> void:
	Economy.is_free = on
	_panel.set_free(on)


## Whether everything can be had without what it normally needs first.
func set_open(on: bool) -> void:
	Progress.is_open = on
	_panel.set_open(on)


## The doctrines that are on.
func doctrines() -> Array[FactionAsset]:
	return Progress.assets.filter(func(asset: FactionAsset) -> bool: return asset in _all_doctrines())


## Have these doctrines from now on, and no others. They are kept in the setup of the run, which is
## saved with it and used again when it starts over.
func set_doctrines(wanted: Array[FactionAsset]) -> void:
	var assets := Progress.assets.filter(
		func(asset: FactionAsset) -> bool: return not asset in _all_doctrines())
	assets.append_array(wanted)
	GameRun.setup.assets = assets
	Progress.bring_assets(assets)
	_panel.set_doctrines(wanted.size())


func _all_doctrines() -> Array[FactionAsset]:
	return (load(Campaign.RECIPE) as CampaignRecipe).doctrines


func _open_doctrines() -> void:
	var window := DoctrinesWindow.new()
	window.doctrines = _all_doctrines()
	window.active = doctrines()
	window.switched.connect(set_doctrines)
	add_child(window)


## Repair the Town Hall after every hit, so that a test can go on.
func _on_building_damaged(building: Node3D, _hp: float) -> void:
	if building == BuildGrid.get_unique("town_hall"):
		BuildGrid.restore_health(building, BuildGrid.full_health_of(building))


# ---------------------------------------------------------------------------
# Input
# ---------------------------------------------------------------------------

func _process(_delta: float) -> void:
	if is_instant:
		for maker: Node in makers:
			maker.call(&"finish_all")
	if _waiting > 0 and not get_tree().paused:
		var count := _waiting
		_waiting = 0
		send_batch(count)
	# The player went on to place a building.
	if _placing and placer.is_placing():
		stop_placing()
	if not _placing:
		return
	var at: Variant = null
	if get_viewport().gui_get_hovered_control() == null:
		at = _ground_at(get_viewport().get_mouse_position())
	var is_blocked := false
	if at != null:
		var cell := BuildGrid.world_to_cell(at)
		is_blocked = _emitter_near(at) == null and _problem(cell) != ""
		_ghost.position = BuildGrid.cell_to_world_center(cell, Vector2i.ONE)
		_ghost_blocked.position = _ghost.position
	_ghost.visible = at != null and not is_blocked
	_ghost_blocked.visible = at != null and is_blocked


func _ground_at(screen_pos: Vector2) -> Variant:
	screen_pos = TubeGlass.to_picture(screen_pos)
	return Terrain.pick(camera.project_ray_origin(screen_pos), camera.project_ray_normal(screen_pos))


## This node comes last in the scene, so it hears of clicks before the selection does.
func _unhandled_input(event: InputEvent) -> void:
	if not _placing:
		return
	if event.is_action_pressed("build_cancel"):
		stop_placing()
		get_viewport().set_input_as_handled()
	elif (
		event is InputEventMouseButton and event.pressed
		and event.button_index == MOUSE_BUTTON_LEFT
	):
		click(event.position)
		get_viewport().set_input_as_handled()


## Remove the emitter at a screen position, or place one there.
func click(screen_pos: Vector2) -> void:
	var at: Variant = _ground_at(screen_pos)
	if at == null:
		return
	var emitter := _emitter_near(at)
	if emitter != null:
		remove_emitter(emitter)
		return
	var problem := place_emitter(BuildGrid.world_to_cell(at))
	if problem != "":
		hud.show_message(problem, UiArt.RED, true)


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

## The waves and the fog save themselves.
func save() -> Dictionary:
	return {
		"is_instant": is_instant, "is_free": Economy.is_free, "is_open": Progress.is_open,
		"emitters": emitters.map(func(emitter: EnemyEmitter) -> Array:
			return [SaveLinks.path_of(emitter.data), emitter.rate, emitter.cell]),
	}


func restore(saved: Dictionary) -> void:
	is_instant = saved["is_instant"]
	_panel.set_instant(is_instant)
	set_free(saved.get("is_free", true))
	set_open(saved.get("is_open", true))
	_panel.set_waves(horde_manager.get_wave_spawner().enabled)
	_panel.set_fog(vision.enabled)
	for row: Array in saved["emitters"]:
		_add_emitter(SaveLinks.data_at(row[0]) as EnemyData, row[1], row[2])
	_update_preview()
