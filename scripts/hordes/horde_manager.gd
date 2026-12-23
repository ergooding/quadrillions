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

## How quickly units close up or spread out around buildings, in units/second.
const SPREAD_SPEED: float = 2.0

## A unit being fought gets away once it is this much further off than it had to
## be to start the fight.
const LET_GO_FACTOR: float = 1.25

# ---------------------------------------------------------------------------
# Runtime state
# ---------------------------------------------------------------------------

## Live unit data array. Dead units are compacted out each frame.
var units: Array[HordeUnit] = []

## Where each enemy type flows. Made again in the background once buildings have
## changed; until that is done, enemies follow the old field around the new walls.
var _fields: Dictionary = {}   # EnemyData -> FlowField
var _grounds: Dictionary = {}   # EnemyData -> FlowGround
var _fields_outdated: bool = true
## The fields being made, and the background task that makes them, or -1.
var _new_fields: Dictionary = {}
var _task: int = -1
## True if buildings have changed since that task started.
var _walls_differ: bool = false

## Turn this off to have new fields at once, so that a scripted run always goes the same.
var flows_in_background: bool = true

## One MultiMeshInstance3D per enemy type, created when the type first spawns.
var _meshes: Dictionary = {}   # EnemyData -> MultiMeshInstance3D

## The waves for this run. Set by main.gd before add_child.
var wave_schedule: WaveSchedule = null

## The map being played. Set by main.gd before add_child.
var map: MapData = null

## WaveSpawner child node.
var _spawner: WaveSpawner = null

## Whether the core has already been destroyed (prevent double-emit).
var _core_dead: bool = false


# ---------------------------------------------------------------------------
# Lifecycle
# ---------------------------------------------------------------------------

func _ready() -> void:
	_build_spawner()
	for wave: WaveData in wave_schedule.waves:
		for data: EnemyData in wave.enemy_types():
			if not _grounds.has(data):
				_grounds[data] = FlowGround.create(map, data, map.run_seed)
	BuildGrid.buildings_changed.connect(_on_layout_changed)
	BuildGrid.building_upgraded.connect(
		func(_building: Node3D, _old: BuildingData, _data: BuildingData) -> void: _on_layout_changed())
	Terrain.opened.connect(_on_opened)
	Terrain.reshaped.connect(func(_area: Rect2i) -> void: _on_layout_changed())

	# Track Town Hall destruction.
	BuildGrid.building_destroyed.connect(_on_building_destroyed)
	BuildGrid.building_settled.connect(_on_building_settled)


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)


func _physics_process(delta: float) -> void:
	_refresh_fields()
	if units.is_empty():
		_update_multimesh()
		return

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

	# In Godot 4, root.get_child(0) would be the first AUTOLOAD, not the main
	# scene — never parent scene content that way.
	add_child(mmi)
	return mmi


# ---------------------------------------------------------------------------
# Wave spawner construction
# ---------------------------------------------------------------------------

func _build_spawner() -> void:
	_spawner = WaveSpawner.new()
	_spawner.name = "WaveSpawner"
	_spawner.schedule = wave_schedule
	_spawner.map = map
	add_child(_spawner)
	_spawner.spawn_unit.connect(spawn)
	_spawner.wave_started.connect(_on_wave_started)
	_spawner.all_waves_completed.connect(_on_all_waves_completed)


# ---------------------------------------------------------------------------
# Unit spawn
# ---------------------------------------------------------------------------

## Add an enemy of a type that enemy_types lists. Returns false if the map is full.
func spawn(data: EnemyData, spawn_pos: Vector3) -> bool:
	if units.size() >= MAX_UNITS:
		return false
	var move := MoveAbility.of(data)
	var attack := AttackAbility.of(data)
	if move == null or attack == null:
		push_error("HordeManager: %s needs a MoveAbility and an AttackAbility" % data.id)
		return false

	if not _meshes.has(data):
		_meshes[data] = _build_multimesh(data)

	var u := HordeUnit.new()
	u.data = data
	u.position = spawn_pos
	u.lane = randf()
	u.speed = move.pick_speed()
	u.weapon = Weapon.new(attack)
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
	return true


## Take all enemies off the map, without loot.
func clear_units() -> void:
	for u: HordeUnit in units:
		u.state = HordeUnit.State.DEAD
		u.unit_target = null
	_compact_dead_units()
	_update_multimesh()


# ---------------------------------------------------------------------------
# Flow
# ---------------------------------------------------------------------------

## The enemy types that can appear in this run.
func enemy_types() -> Array[EnemyData]:
	var result: Array[EnemyData] = []
	result.assign(_grounds.keys())
	return result


## The ground as an enemy type experiences it in this run.
func ground_for(data: EnemyData) -> FlowGround:
	return _grounds[data]


## BuildGrid reports a changed layout right after this.
func _on_opened(cell: Vector2i) -> void:
	for data: EnemyData in _grounds:
		_grounds[data] = _grounds[data].with_changed(map, cell)


func _on_layout_changed() -> void:
	_fields_outdated = true


## Take over the fields that are done, and start on new ones if buildings have changed.
func _refresh_fields() -> void:
	if _task >= 0 and (WorkerThreadPool.is_task_completed(_task) or (
		_fields.is_empty() and not units.is_empty()
	)):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_fields = _new_fields
		# More may have changed meanwhile.
		_fields_outdated = _fields_outdated or _walls_differ
	if not _fields_outdated:
		return
	var layout := FlowLayout.create()
	for field: FlowField in _fields.values():
		field.walls = layout.walls
	if _task >= 0:
		_walls_differ = true
		_fields_outdated = false
		return
	_fields_outdated = false
	_walls_differ = false
	_new_fields = {}
	if flows_in_background:
		_task = WorkerThreadPool.add_task(_make_fields.bind(_grounds.duplicate(), layout, _new_fields))
	else:
		_make_fields(_grounds, layout, _new_fields)
		_fields = _new_fields


## Runs in the background, so it only touches what it is given.
static func _make_fields(grounds: Dictionary, layout: FlowLayout, result: Dictionary) -> void:
	for data: EnemyData in grounds:
		var field := FlowField.new(grounds[data], layout)
		field.prepare_breach()
		result[data] = field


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
	var field: FlowField = _fields[u.data]
	var ahead := field.building_ahead(u.position)
	if ahead.x >= 0:
		var building := BuildGrid.get_building(ahead)
		if building == null:
			return   # it fell a moment ago, and the fields don't know yet
		if BuildGrid.distance_to_building(building, u.position) <= u.weapon.ability.reach:
			_enter_attack(u, building)
			return

	field.step(u, delta)
	if u.velocity.length_squared() > 0.01:
		u.facing = u.velocity.normalized()
	var wanted_offset := u.preferred_offset if _has_room(u) else Vector3.ZERO
	u.lateral_offset = u.lateral_offset.move_toward(wanted_offset, SPREAD_SPEED * delta)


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
			if not BuildGrid.is_free(BuildGrid.world_to_cell(at + corner * u.data.radius)):
				return false
	return true


func _update_attacking(u: HordeUnit, delta: float) -> void:
	if u.unit_target != null:
		_update_fighting(u, delta)
		return

	if u.attack_target == null or not is_instance_valid(u.attack_target):
		# Target is gone (destroyed) — switch back to moving.
		_stop_attacking(u)
		return

	if BuildGrid.is_walking(u.attack_target) and (
		BuildGrid.distance_to_building(u.attack_target, u.drawn_position())
		> u.data.unit_reach * LET_GO_FACTOR
	):
		_stop_attacking(u)   # it walked away
		return

	u.weapon.tick(delta)
	if u.weapon.is_ready():
		u.weapon.use()
		BuildGrid.damage_building(u.attack_target, u.weapon.ability.damage)
		# damage_building may have freed the node; guard below catches it next tick.


## Leave the building it was attacking and head for the Town Hall again.
func _stop_attacking(u: HordeUnit) -> void:
	u.attack_target = null
	if u.unit_target == null:
		u.state = HordeUnit.State.MOVING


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
	u.weapon.tick(delta)
	if u.weapon.is_ready():
		u.weapon.use()
		u.unit_target.hp -= u.weapon.ability.damage


func _enter_attack(u: HordeUnit, target: Node3D) -> void:
	if target == null or not is_instance_valid(target):
		return
	u.state = HordeUnit.State.ATTACKING
	u.velocity = Vector3.ZERO
	u.attack_target = target
	u.weapon.cooldown = 0.0   # attack immediately on first tick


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
		pos.y = 0.0
		pos.y = Terrain.height_at(pos) + u.data.height * 0.5   # capsule center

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

func _on_building_destroyed(_node: Node3D, data: BuildingData) -> void:
	if data.id == "town_hall" and not _core_dead:
		_core_dead = true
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

## False if walls or cliffs certainly separate two spots, because only one of them has
## an open way to the Town Hall. Much quicker than looking for a path that isn't there.
func may_connect(a: Vector3, b: Vector3) -> bool:
	if _fields.is_empty():
		return true
	var field: FlowField = _fields.values()[0]
	return field.is_open(a) == field.is_open(b)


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
		enemy.velocity = Vector3.ZERO
		enemy.weapon.cooldown = enemy.weapon.ability.interval * 0.5


## Make the enemies that a walking building touches stop and attack it, unless
## they are already fighting.
func engage_building(building: Node3D) -> void:
	for enemy: HordeUnit in units:
		if (
			enemy.state == HordeUnit.State.MOVING
			and BuildGrid.distance_to_building(building, enemy.drawn_position()) <= enemy.data.unit_reach
		):
			_enter_attack(enemy, building)
			enemy.weapon.cooldown = enemy.weapon.ability.interval * 0.5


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
