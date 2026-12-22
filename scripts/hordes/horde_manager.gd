## HordeManager — owns the horde simulation, rendering, and wave lifecycle.
## Created by main.gd and added as a scene child (NOT an autoload).
## Depends on: NavManager (autoload), BuildGrid (autoload), Economy (autoload).
class_name HordeManager
extends Node

# ---------------------------------------------------------------------------
# Signals
# ---------------------------------------------------------------------------

## Re-exported wave signals for main.gd / HUD convenience.
signal wave_started(index: int, size: int)
signal all_waves_completed

## Emitted when the Town Hall is destroyed. Phase 3 uses this for defeat UI.
signal core_destroyed

## Emitted each time a unit's HP reaches zero. Used by HUD kill counter.
signal unit_killed

## Emitted with what a kill yielded, as resource id -> amount.
signal unit_looted(position: Vector3, loot: Dictionary)

# ---------------------------------------------------------------------------
# Constants
# ---------------------------------------------------------------------------

## Hard cap on units alive at once, across all types.
const MAX_UNITS: int = 300

## How many path queries to process per frame (keeps frame time bounded).
const MAX_REPATH_PER_FRAME: int = 20

## Distance (squared) at which a unit considers itself "close enough" to its
## current waypoint to advance to the next one.
const WAYPOINT_REACH_DIST_SQ: float = 0.5 * 0.5

## Radius (in grid cells) to search for nearest building when path is blocked.
const BLOCKED_SEARCH_RADIUS: int = 4

## How quickly units close up or spread out around buildings, in units/second.
const SPREAD_SPEED: float = 2.0

## A unit being fought gets away once it is this much further off than it had to
## be to start the fight.
const LET_GO_FACTOR: float = 1.25

## Ground Y level.
const GROUND_Y: float = 0.0

# ---------------------------------------------------------------------------
# Runtime state
# ---------------------------------------------------------------------------

## Live unit data array. Dead units are compacted out each frame.
var units: Array[HordeUnit] = []

## Queue of units awaiting a path query (units are processed FIFO,
## MAX_REPATH_PER_FRAME per physics frame).
var _repath_queue: Array[HordeUnit] = []

## Cached Town Hall world position — updated each time navmesh_updated fires.
var _town_hall_pos: Vector3 = Vector3.ZERO
var _town_hall_valid: bool = false

## One MultiMeshInstance3D per enemy type, created when the type first spawns.
var _meshes: Dictionary = {}   # EnemyData -> MultiMeshInstance3D

## The waves for this run. Set by main.gd before add_child.
var wave_schedule: WaveSchedule = null

## WaveSpawner child node.
var _spawner: WaveSpawner = null

## Whether the core has already been destroyed (prevent double-emit).
var _core_dead: bool = false


# ---------------------------------------------------------------------------
# Lifecycle
# ---------------------------------------------------------------------------

func _ready() -> void:
	_build_spawner()
	_cache_town_hall()

	# Repath all units whenever the navmesh finishes a rebake.
	NavManager.navmesh_updated.connect(_on_navmesh_updated)

	# Track Town Hall destruction.
	BuildGrid.building_destroyed.connect(_on_building_destroyed)
	BuildGrid.building_settled.connect(_on_building_settled)


func _physics_process(delta: float) -> void:
	if units.is_empty():
		_update_multimesh()
		return

	_process_repath_queue()
	_update_units(delta)
	_compact_dead_units()
	_update_multimesh()


# ---------------------------------------------------------------------------
# MultiMesh construction
# ---------------------------------------------------------------------------

func _build_multimesh(data: EnemyData) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = MAX_UNITS
	mm.visible_instance_count = 0

	var mesh := CapsuleMesh.new()
	mesh.radius = data.radius
	mesh.height = data.height
	mm.mesh = mesh

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "HordeMesh_" + data.id
	mmi.multimesh = mm

	# Material applied via material_override on the MMI node.
	# This overrides the surface material for all instances.
	var mat := StandardMaterial3D.new()
	mat.albedo_color = data.color
	mmi.material_override = mat

	# Parent to HordeManager itself: main.gd adds HordeManager outside the
	# NavigationRegion3D subtree, so capsule meshes never enter the navmesh
	# bake parse. (In Godot 4, root.get_child(0) would be the first AUTOLOAD,
	# not the main scene — never parent scene content that way.)
	add_child(mmi)
	return mmi


# ---------------------------------------------------------------------------
# Wave spawner construction
# ---------------------------------------------------------------------------

func _build_spawner() -> void:
	_spawner = WaveSpawner.new()
	_spawner.name = "WaveSpawner"
	_spawner.schedule = wave_schedule
	add_child(_spawner)
	_spawner.spawn_unit.connect(_on_spawn_unit)
	_spawner.wave_started.connect(_on_wave_started)
	_spawner.all_waves_completed.connect(_on_all_waves_completed)


# ---------------------------------------------------------------------------
# Town Hall position cache
# ---------------------------------------------------------------------------

func _cache_town_hall() -> void:
	var th: Node3D = BuildGrid.get_unique("town_hall")
	if th != null:
		_town_hall_pos = th.position
		_town_hall_valid = true
	else:
		_town_hall_valid = false


# ---------------------------------------------------------------------------
# Unit spawn
# ---------------------------------------------------------------------------

func _on_spawn_unit(data: EnemyData, spawn_pos: Vector3) -> void:
	if units.size() >= MAX_UNITS:
		return

	if not _meshes.has(data):
		_meshes[data] = _build_multimesh(data)

	var u := HordeUnit.new()
	u.data = data
	u.position = spawn_pos
	u.speed = randf_range(data.min_speed, data.max_speed)
	u.hp = data.max_health
	u.state = HordeUnit.State.MOVING

	# Per-unit lateral offset: small random XZ jitter so units spread out.
	u.preferred_offset = Vector3(
		randf_range(-0.5, 0.5),
		0.0,
		randf_range(-0.5, 0.5)
	)
	u.lateral_offset = u.preferred_offset

	units.append(u)
	_enqueue_repath(u)


# ---------------------------------------------------------------------------
# Path queries
# ---------------------------------------------------------------------------

func _enqueue_repath(unit: HordeUnit) -> void:
	if unit.repath_queued:
		return
	unit.repath_queued = true
	_repath_queue.append(unit)


func _process_repath_queue() -> void:
	if not _town_hall_valid:
		return
	var processed: int = 0
	while _repath_queue.size() > 0 and processed < MAX_REPATH_PER_FRAME:
		var u: HordeUnit = _repath_queue.pop_front()
		u.repath_queued = false
		if u.state == HordeUnit.State.DEAD:
			continue
		_compute_path(u)
		processed += 1


func _compute_path(u: HordeUnit) -> void:
	if NavManager.nav_region == null:
		return
	var nav_map: RID = NavManager.nav_region.get_navigation_map()
	if not nav_map.is_valid():
		return
	var from: Vector3 = u.position
	var to: Vector3 = _town_hall_pos
	var path: PackedVector3Array = NavigationServer3D.map_get_path(nav_map, from, to, true)
	u.path = path
	u.path_index = 0


# ---------------------------------------------------------------------------
# Unit update loop
# ---------------------------------------------------------------------------

func _update_units(delta: float) -> void:
	for u: HordeUnit in units:
		match u.state:
			HordeUnit.State.MOVING:
				_update_moving(u, delta)
			HordeUnit.State.ATTACKING:
				_update_attacking(u, delta)
			HordeUnit.State.DEAD:
				pass


func _update_moving(u: HordeUnit, delta: float) -> void:
	# No path or path exhausted: re-request.
	if u.path.size() == 0:
		_enqueue_repath(u)
		return

	# Advance along path polyline.
	if u.path_index >= u.path.size():
		# Path is exhausted — check if we arrived near the Town Hall.
		if _town_hall_valid:
			var dist_sq: float = u.position.distance_squared_to(_town_hall_pos)
			if dist_sq <= u.data.attack_range * u.data.attack_range:
				_enter_attack(u, BuildGrid.get_unique("town_hall"))
				return
		# Partial path (goal walled off): find nearest attackable building.
		var target: Node3D = find_nearest_building(u.position)
		if target != null:
			_enter_attack(u, target)
		else:
			# Nothing nearby — clear path and repath next time.
			u.path = PackedVector3Array()
		return

	# Move toward next waypoint.
	var wp: Vector3 = u.path[u.path_index]
	wp.y = GROUND_Y   # clamp to ground
	var diff: Vector3 = wp - u.position
	var dist_sq: float = diff.x * diff.x + diff.z * diff.z

	if dist_sq < WAYPOINT_REACH_DIST_SQ:
		u.path_index += 1
		return

	var dir: Vector3 = diff.normalized()
	u.position += dir * u.speed * delta
	var wanted_offset := u.preferred_offset if _has_room(u) else Vector3.ZERO
	u.lateral_offset = u.lateral_offset.move_toward(wanted_offset, SPREAD_SPEED * delta)
	u.position.y = GROUND_Y
	u.facing = dir

	# Check if we are now within attack range of the Town Hall.
	if _town_hall_valid:
		var th_dist_sq: float = u.position.distance_squared_to(_town_hall_pos)
		if th_dist_sq <= u.data.attack_range * u.data.attack_range:
			_enter_attack(u, BuildGrid.get_unique("town_hall"))


## True if a unit can be drawn at its preferred offset without cutting into a
## building, here and a little further on.
func _has_room(u: HordeUnit) -> bool:
	var spot := u.position + u.preferred_offset
	for ahead: float in [0.0, 1.0]:
		var at := spot + u.facing * ahead
		for corner: Vector3 in [
			Vector3(-1.0, 0.0, -1.0), Vector3(1.0, 0.0, -1.0),
			Vector3(-1.0, 0.0, 1.0), Vector3(1.0, 0.0, 1.0),
		]:
			if BuildGrid.is_occupied(BuildGrid.world_to_cell(at + corner * u.data.radius)):
				return false
	return true


func _update_attacking(u: HordeUnit, delta: float) -> void:
	if u.unit_target != null:
		_update_fighting(u, delta)
		return

	if u.attack_target == null or not is_instance_valid(u.attack_target):
		# Target is gone (destroyed) — switch back to moving and repath.
		_stop_attacking(u)
		return

	if BuildGrid.is_walking(u.attack_target) and (
		BuildGrid.distance_to_building(u.attack_target, u.drawn_position())
		> u.data.unit_reach * LET_GO_FACTOR
	):
		_stop_attacking(u)   # it walked away
		return

	u.attack_cooldown -= delta
	if u.attack_cooldown <= 0.0:
		u.attack_cooldown = u.data.attack_interval
		BuildGrid.damage_building(u.attack_target, u.data.attack_damage)
		# damage_building may have freed the node; guard below catches it next tick.


## Leave the building it was attacking and head for the Town Hall again.
func _stop_attacking(u: HordeUnit) -> void:
	u.attack_target = null
	if u.unit_target == null:
		u.state = HordeUnit.State.MOVING
	u.path = PackedVector3Array()
	_enqueue_repath(u)


## Fight one of the player's units until it is dead or out of reach, and then
## carry on with whatever it was doing before.
func _update_fighting(u: HordeUnit, delta: float) -> void:
	var offset := u.unit_target.position - u.drawn_position()
	if not u.unit_target.is_alive() or offset.length() > u.data.unit_reach * LET_GO_FACTOR:
		u.unit_target = null
		if u.attack_target == null:
			u.state = HordeUnit.State.MOVING
		return

	if offset.length_squared() > 0.0001:
		u.facing = offset.normalized()
	u.attack_cooldown -= delta
	if u.attack_cooldown <= 0.0:
		u.attack_cooldown = u.data.attack_interval
		u.unit_target.hp -= u.data.attack_damage


func _enter_attack(u: HordeUnit, target: Node3D) -> void:
	if target == null or not is_instance_valid(target):
		return
	u.state = HordeUnit.State.ATTACKING
	u.attack_target = target
	u.attack_cooldown = 0.0   # attack immediately on first tick


# ---------------------------------------------------------------------------
# Nearest building search (for blocked path fallback)
# ---------------------------------------------------------------------------

## Find the closest placed building within BLOCKED_SEARCH_RADIUS cells.
## Iterates occupied cells in a square around the unit's grid position.
func find_nearest_building(world_pos: Vector3) -> Node3D:
	var center_cell: Vector2i = BuildGrid.world_to_cell(world_pos)
	var best_node: Node3D = null
	var best_dist_sq: float = INF

	for dx: int in range(-BLOCKED_SEARCH_RADIUS, BLOCKED_SEARCH_RADIUS + 1):
		for dy: int in range(-BLOCKED_SEARCH_RADIUS, BLOCKED_SEARCH_RADIUS + 1):
			var cell: Vector2i = Vector2i(center_cell.x + dx, center_cell.y + dy)
			var node: Node3D = BuildGrid.get_building_at_world(
				Vector3(float(cell.x) + 0.5, 0.0, float(cell.y) + 0.5)
			) as Node3D
			if node == null:
				continue
			var node_dist_sq: float = world_pos.distance_squared_to(node.position)
			if node_dist_sq < best_dist_sq:
				best_dist_sq = node_dist_sq
				best_node = node

	return best_node


# ---------------------------------------------------------------------------
# Dead-unit compaction
# ---------------------------------------------------------------------------

func _compact_dead_units() -> void:
	var i: int = units.size() - 1
	while i >= 0:
		if units[i].state == HordeUnit.State.DEAD:
			units.remove_at(i)
		i -= 1


# ---------------------------------------------------------------------------
# Multimesh write-back
# ---------------------------------------------------------------------------

func _update_multimesh() -> void:
	# How many units of each type have been written so far this frame.
	var counts: Dictionary = {}
	for data: EnemyData in _meshes:
		counts[data] = 0

	# CapsuleMesh default orientation is Y-up, which is correct already.
	# We rotate each instance so the capsule faces its movement direction.
	for u: HordeUnit in units:
		var pos: Vector3 = u.position + u.lateral_offset
		pos.y = GROUND_Y + u.data.height * 0.5   # capsule center

		# Build a basis where +Z faces the unit's movement direction.
		var forward: Vector3 = u.facing
		if forward.length_squared() < 0.001:
			forward = Vector3(0.0, 0.0, 1.0)
		var up: Vector3 = Vector3.UP
		var right: Vector3 = up.cross(forward).normalized()
		if right.length_squared() < 0.001:
			right = Vector3(1.0, 0.0, 0.0)
		var adjusted_up: Vector3 = forward.cross(right).normalized()

		var basis := Basis(right, adjusted_up, forward)
		var xform := Transform3D(basis, pos)
		var index: int = counts[u.data]
		_meshes[u.data].multimesh.set_instance_transform(index, xform)
		counts[u.data] = index + 1

	for data: EnemyData in _meshes:
		_meshes[data].multimesh.visible_instance_count = counts[data]


# ---------------------------------------------------------------------------
# Signal handlers
# ---------------------------------------------------------------------------

func _on_navmesh_updated() -> void:
	# Cache fresh Town Hall position.
	_cache_town_hall()
	# Re-queue all living units for path recomputation.
	for u: HordeUnit in units:
		if u.state != HordeUnit.State.DEAD:
			_enqueue_repath(u)


func _on_building_destroyed(_node: Node3D, data: BuildingData) -> void:
	if data.id == "town_hall" and not _core_dead:
		_core_dead = true
		_town_hall_valid = false
		core_destroyed.emit()


## A walking building stands again. Zombies treat it like any other from now on,
## so they only attack it if it closes their way.
func _on_building_settled(node: Node3D, _data: BuildingData, _cell: Vector2i) -> void:
	for u: HordeUnit in units:
		if u.attack_target == node and u.state != HordeUnit.State.DEAD:
			_stop_attacking(u)


func _on_wave_started(index: int, size: int) -> void:
	wave_started.emit(index, size)


func _on_all_waves_completed() -> void:
	all_waves_completed.emit()


# ---------------------------------------------------------------------------
# Public query
# ---------------------------------------------------------------------------

## Returns true if all spawned units are dead (used by post-final-wave win check).
func all_units_dead() -> bool:
	return units.is_empty()


## Returns the WaveSpawner child so external systems (HUD) can read wave state.
func get_wave_spawner() -> WaveSpawner:
	return _spawner


## Make an enemy turn on one of the player's units, unless it is already
## fighting one.
func engage(enemy: HordeUnit, unit: PlayerUnit) -> void:
	if enemy.state == HordeUnit.State.DEAD or enemy.unit_target != null:
		return
	enemy.unit_target = unit
	if enemy.state == HordeUnit.State.MOVING:
		enemy.state = HordeUnit.State.ATTACKING
		enemy.attack_cooldown = enemy.data.attack_interval * 0.5


## Make the enemies that a walking building touches stop and attack it, unless
## they are already fighting.
func engage_building(building: Node3D) -> void:
	for enemy: HordeUnit in units:
		if (
			enemy.state == HordeUnit.State.MOVING
			and BuildGrid.distance_to_building(building, enemy.drawn_position()) <= enemy.data.unit_reach
		):
			_enter_attack(enemy, building)
			enemy.attack_cooldown = enemy.data.attack_interval * 0.5


## Apply damage to a unit. When HP reaches zero, sets state to DEAD, emits
## unit_killed and gives the player its loot.
## TowerSystem and UnitManager call this instead of mutating unit fields directly.
func damage_unit(unit: HordeUnit, amount: float) -> void:
	if unit.state == HordeUnit.State.DEAD:
		return
	unit.hp -= amount
	if unit.hp <= 0.0:
		unit.state = HordeUnit.State.DEAD
		unit.unit_target = null
		unit_killed.emit()
		var loot := unit.data.roll_loot()
		Economy.add(loot)
		unit_looted.emit(unit.position + unit.lateral_offset, loot)


## Returns the number of live (non-DEAD) units currently tracked.
## Compaction runs each frame so units.size() is accurate enough for a HUD counter.
func alive_count() -> int:
	return units.size()
