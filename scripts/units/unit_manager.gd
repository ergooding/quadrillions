## UnitManager — moves, fights with and draws the player's units.
## Created by main.gd and added as a scene child (NOT an autoload).
##
## Each unit guards a post: it goes after enemies that come near the post and
## then walks back. The player's orders change that; see PlayerUnit.Order. Units find their way on a navmesh with the same gaps as the enemies' flow, so
## walls stop them just the same.
class_name UnitManager
extends Node

## Emitted when one of the player's units has died.
signal unit_lost(unit: PlayerUnit)

## Hard cap on units alive at once, across all types.
const MAX_UNITS: int = 200

## Seconds between two looks around. Finding targets and paths happens only then.
const THINK_INTERVAL: float = 0.25

## How many of the nearest enemies a unit checks for a way to reach them.
const TARGETS_TRIED: int = 3

## Distance between neighbors around a rally flag.
const POST_SPACING: float = 1.0

## How fast units that overlap move apart, in units/second.
const SEPARATION_SPEED: float = 1.5

# Injected by main.gd before add_child.
var horde_manager: HordeManager = null
## Parent for the shots.
var effects_parent: Node3D = null

var units: Array[PlayerUnit] = []

## One MultiMeshInstance3D per unit type, created when the type first appears. A type with a
## model has a UnitModel instead.
var _meshes: Dictionary = {}   # UnitData -> MultiMeshInstance3D
var _models: Dictionary = {}   # UnitData -> UnitModel


func _ready() -> void:
	NavManager.navmesh_updated.connect(_on_navmesh_updated)


func _exit_tree() -> void:
	# A unit and the enemy it fights refer to each other, which would keep both
	# in memory after a restart.
	for unit: PlayerUnit in units:
		unit.target = null
		unit.prey = null
		unit.queued = []


## Add a unit at a spot on the ground, guarding a place around a rally point.
func spawn(data: UnitData, at: Vector3, trainer: Node3D, rally: Vector3) -> PlayerUnit:
	if data.model != null and not _models.has(data):
		_models[data] = UnitModel.new(data)
		add_child(_models[data])
	elif data.model == null and not _meshes.has(data):
		_meshes[data] = _build_mesh(data)
	var unit := PlayerUnit.new(data)
	unit.position = at
	unit.trainer_id = trainer.get_instance_id()
	unit.place = _free_place(unit.trainer_id)
	unit.think_left = randf() * THINK_INTERVAL
	units.append(unit)
	_set_post(unit, rally)
	return unit


## Move the post of every unit a building has trained.
func move_posts(trainer: Node3D, rally: Vector3) -> void:
	var id := trainer.get_instance_id()
	for unit: PlayerUnit in units:
		if unit.trainer_id == id:
			_set_post(unit, rally)


## Send units to a spot, which becomes their post. They stand around it like around a flag.
## They don't stop for enemies, unless they are to fight on the way. first_place is the place
## around the spot that the first of them gets.
func order_move(
		group: Array[PlayerUnit], to: Vector3, fight: bool = false, first_place: int = 0) -> void:
	for i: int in range(group.size()):
		var unit := group[i]
		_begin_order(unit, PlayerUnit.Order.ADVANCE if fight else PlayerUnit.Order.MOVE)
		unit.is_under_way = true
		unit.post = _place_around(to, first_place + i)


## Have units go back and forth between where they are and a spot, until their next order.
func order_patrol(group: Array[PlayerUnit], to: Vector3, first_place: int = 0) -> void:
	for i: int in range(group.size()):
		var unit := group[i]
		_begin_order(unit, PlayerUnit.Order.PATROL)
		unit.is_under_way = true
		unit.patrol_from = unit.position
		unit.post = _place_around(to, first_place + i)


## Have units go after one enemy until it is dead. Then they guard the spot they got to.
## Only for units that can attack.
func order_attack(group: Array[PlayerUnit], enemy: HordeUnit) -> void:
	for unit: PlayerUnit in group:
		_begin_order(unit, PlayerUnit.Order.ATTACK)
		unit.prey = enemy
		unit.is_under_way = true


## Have units drop what they are doing and guard the spot where they are.
func order_stop(group: Array[PlayerUnit]) -> void:
	for unit: PlayerUnit in group:
		_begin_order(unit, PlayerUnit.Order.GUARD)
		_stay(unit)


## Have units stay exactly where they are. They only fight what they can reach from there.
func order_hold(group: Array[PlayerUnit]) -> void:
	for unit: PlayerUnit in group:
		_begin_order(unit, PlayerUnit.Order.HOLD)
		_stay(unit)


## Hand the units of a building that is gone to the one put back in its place.
func change_trainer(old_id: int, trainer: Node3D) -> void:
	for unit: PlayerUnit in units:
		if unit.trainer_id == old_id:
			unit.trainer_id = trainer.get_instance_id()


## Send a unit to work somewhere, instead of standing at its post.
func send(unit: PlayerUnit, to: Vector3) -> void:
	unit.has_task = true
	unit.is_under_way = false
	unit.task_spot = to
	unit.needs_path = true


## Have a unit stay where it is for its task.
func hold(unit: PlayerUnit) -> void:
	unit.task_spot = unit.position
	unit.mover.follow(PackedVector3Array())


## End a unit's task, so that it goes back to its post.
func release(unit: PlayerUnit) -> void:
	unit.has_task = false
	unit.needs_path = true


## How close a unit could get to a spot: where the way there ends.
func end_of_way(unit: PlayerUnit, to: Vector3) -> Vector3:
	var path := _find_path(unit.position, to)
	return unit.position if path.is_empty() else path[-1]


func _physics_process(delta: float) -> void:
	for unit: PlayerUnit in units:
		if unit.is_alive():
			_update_unit(unit, delta)
			_mend(unit, delta)
	_separate(delta)
	_remove_dead()
	_update_meshes(delta)


## Take health from a unit, less what its armor stops. Enemies call this.
func damage(unit: PlayerUnit, amount: float) -> void:
	if not unit.is_alive():
		return
	unit.hp -= AttackAbility.damage_to(unit.data, amount)
	if not unit.is_alive():
		var ability := BurstAbility.of(unit.data)
		if ability != null:
			_go_off(unit.position, ability)


## Hurt every unit around a spot.
func blast(at: Vector3, radius: float, amount: float) -> void:
	for unit: PlayerUnit in units:
		if unit.position.distance_to(at) <= radius:
			damage(unit, amount)


## The nearest unit that an attack can hit from a spot at a height, or null.
func nearest_in_reach(attack: AttackAbility, from: Vector3, height: float) -> PlayerUnit:
	var nearest: PlayerUnit = null
	var nearest_distance := INF
	for unit: PlayerUnit in units:
		var distance := from.distance_to(unit.position)
		if (
			distance < nearest_distance and unit.is_alive()
			and attack.can_reach(from, height, unit.position)
		):
			nearest_distance = distance
			nearest = unit
	return nearest


func _go_off(at: Vector3, ability: BurstAbility) -> void:
	horde_manager.blast(at, ability.radius, ability.damage * Progress.factor(StatBonus.Stat.UNIT_DAMAGE))
	horde_manager.burst.emit(at, ability.radius, ability.color)
	if ability.ignites:
		horde_manager.ignited.emit(at, ability.radius, 1.0, false)


func _mend(unit: PlayerUnit, delta: float) -> void:
	var mend := MendAbility.of(unit.data)
	if mend == null:
		return
	unit.mend_left -= delta
	if unit.mend_left > 0.0:
		return
	unit.mend_left = mend.interval
	for other: PlayerUnit in units:
		if other.is_alive() and other.position.distance_to(unit.position) <= mend.radius:
			other.hp = maxf(other.hp, minf(other.hp + mend.amount, other.max_health()))


# ---------------------------------------------------------------------------
# Posts
# ---------------------------------------------------------------------------

## The first place around the flag that no other unit from the building has.
func _free_place(trainer_id: int) -> int:
	var taken: Dictionary = {}
	for unit: PlayerUnit in units:
		if unit.trainer_id == trainer_id:
			taken[unit.place] = true
	var place := 0
	while taken.has(place):
		place += 1
	return place


## Forget the last order. Whoever gave the unit work must be told as well.
func _begin_order(unit: PlayerUnit, order: PlayerUnit.Order) -> void:
	unit.order = order
	unit.prey = null
	unit.target = null
	unit.has_task = false
	unit.was_sent = true
	unit.is_under_way = false
	unit.is_off_duty = false
	unit.queued = []
	unit.needs_path = true


func _stay(unit: PlayerUnit) -> void:
	unit.is_off_duty = true
	unit.post = unit.position
	unit.mover.follow(PackedVector3Array())


func _set_post(unit: PlayerUnit, rally: Vector3) -> void:
	_begin_order(unit, PlayerUnit.Order.GUARD)
	unit.was_sent = false
	unit.post = _place_around(rally, unit.place)


func _place_around(middle: Vector3, place: int) -> Vector3:
	# Places fill outward in a spiral, like the seeds of a sunflower.
	var out := POST_SPACING * sqrt(place)
	var turn := place * 2.4
	var edge := BuildGrid.GRID_SIZE - 0.5
	return Vector3(
		clampf(middle.x + cos(turn) * out, 0.5, edge), 0.0,
		clampf(middle.z + sin(turn) * out, 0.5, edge)
	)


# ---------------------------------------------------------------------------
# Behavior
# ---------------------------------------------------------------------------

func _update_unit(unit: PlayerUnit, delta: float) -> void:
	if unit.weapon != null:
		unit.weapon.tick(delta)
	unit.think_left -= delta
	if unit.think_left <= 0.0:
		unit.think_left += THINK_INTERVAL
		_think(unit)
	if unit.target != null and _is_fightable(unit.target) and _can_hit(unit, unit.target):
		_attack(unit)
	else:
		unit.position = unit.mover.walk(unit.position, delta)
		# The end of the way to an enemy is not where it was sent.
		if (
			unit.is_under_way and unit.target == null
			and not unit.needs_path and not unit.mover.is_walking()
		):
			if unit.order == PlayerUnit.Order.PATROL:
				var turned_at := unit.post
				unit.post = unit.patrol_from
				unit.patrol_from = turned_at
				unit.needs_path = true
			else:
				unit.is_under_way = false
				unit.order = PlayerUnit.Order.GUARD


func _think(unit: PlayerUnit) -> void:
	var was_busy := unit.target != null
	if unit.prey != null and not _is_fightable(unit.prey):
		# Its order is done.
		unit.prey = null
		unit.order = PlayerUnit.Order.GUARD
		unit.is_under_way = false
		unit.post = unit.position
	unit.target = _choose_target(unit)
	if unit.target == null and (was_busy or unit.needs_path):
		var goal := unit.task_spot if unit.has_task else unit.post
		unit.mover.follow(_find_path(unit.position, _standable(goal)))
	unit.needs_path = false


## The enemy it was ordered to attack, or else the nearest one worth fighting: one it
## can hit from here, or one near its post that it can get to. Sets the path to it.
## Enemies it is touching fight back, also if it can't fight itself.
func _choose_target(unit: PlayerUnit) -> HordeUnit:
	var guard_sq := unit.data.guard_range * unit.data.guard_range
	var is_passing := unit.is_under_way and unit.order == PlayerUnit.Order.MOVE
	# On its way it looks around itself.
	var advances := unit.is_under_way and unit.order in [
		PlayerUnit.Order.ADVANCE, PlayerUnit.Order.PATROL
	]
	var middle := unit.position if advances else unit.post
	var near_post: Array[HordeUnit] = []
	var in_reach: HordeUnit = null
	var in_reach_distance := INF
	var height := Terrain.ground_height(unit.position)
	var looks := maxf(
		middle.distance_to(unit.position) + unit.data.guard_range,
		unit.weapon.ability.longest_reach(height) if unit.weapon != null else 0.0
	)
	for enemy: HordeUnit in horde_manager.index.around(unit.position, looks):
		var distance := unit.position.distance_to(enemy.drawn_position())
		if distance <= enemy.data.unit_reach:
			horde_manager.engage(enemy, unit)
		if unit.weapon == null or is_passing or unit.prey != null:
			continue
		if distance < in_reach_distance and unit.weapon.ability.can_reach(
			unit.position, height, enemy.drawn_position()
		):
			in_reach = enemy
			in_reach_distance = distance
		elif (
			middle.distance_squared_to(enemy.position) <= guard_sq
			and horde_manager.may_connect(unit.position, enemy.position)
		):
			near_post.append(enemy)
	var from := unit.position
	if unit.prey != null:
		if not _can_hit(unit, unit.prey):
			unit.mover.follow(_find_path(from, unit.prey.drawn_position()))
		return unit.prey
	if (
		in_reach != null or not unit.mover.can_move() or unit.order == PlayerUnit.Order.HOLD
	):
		return in_reach

	near_post.sort_custom(func(a: HordeUnit, b: HordeUnit) -> bool:
		return from.distance_squared_to(a.position) < from.distance_squared_to(b.position))
	for enemy: HordeUnit in near_post.slice(0, TARGETS_TRIED):
		var path := _find_path(from, enemy.drawn_position())
		if _leads_to(path, from, enemy.drawn_position(), unit):
			unit.mover.follow(path)
			return enemy
	return null


## True if a path ends close enough to hit something at a spot, without a long
## way around walls.
func _leads_to(path: PackedVector3Array, from: Vector3, goal: Vector3, unit: PlayerUnit) -> bool:
	if path.is_empty() or not unit.weapon.ability.can_reach(
		path[-1], Terrain.ground_height(path[-1]), goal
	):
		return false
	var length := 0.0
	var last := from
	for point: Vector3 in path:
		length += last.distance_to(point)
		last = point
	return length <= unit.data.guard_range * 2.0


func _is_fightable(enemy: HordeUnit) -> bool:
	return enemy.state != HordeUnit.State.DEAD


func _can_hit(unit: PlayerUnit, enemy: HordeUnit) -> bool:
	return unit.weapon.ability.can_reach(
		unit.position, Terrain.ground_height(unit.position), enemy.drawn_position()
	)


func _attack(unit: PlayerUnit) -> void:
	var at := unit.target.drawn_position()
	unit.mover.face(at - unit.position)
	if unit.weapon.is_ready():
		var ability := BurstAbility.of(unit.data)
		if ability != null and ability.on_contact:
			unit.hp = 0.0
			_go_off(unit.position, ability)
			return
		unit.weapon.attack(unit.target, unit.position, at, horde_manager, effects_parent)


# ---------------------------------------------------------------------------
# Movement
# ---------------------------------------------------------------------------

func _find_path(from: Vector3, to: Vector3) -> PackedVector3Array:
	if NavManager.nav_region == null:
		return PackedVector3Array()
	var map := NavManager.nav_region.get_navigation_map()
	if NavigationServer3D.map_get_iteration_id(map) == 0:
		return PackedVector3Array()   # the run has only just started
	# A building may have been placed on top of the unit. Step out of it first.
	var start := _standable(from)
	var path := NavigationServer3D.map_get_path(map, start, to, true)
	for i: int in range(path.size()):
		path[i].y = 0.0
	if start != from:
		path.insert(0, start)
	return path


## A spot, or the middle of the nearest free cell if a building is there.
func _standable(at: Vector3) -> Vector3:
	var cell := BuildGrid.world_to_cell(at)
	if BuildGrid.is_free(cell):
		return at
	return BuildGrid.cell_to_world_center(BuildGrid.nearest_free_cell(cell), Vector2i.ONE)


## Push apart units that overlap, so that a squad doesn't look like one unit.
## Units standing at their post stay where they are, and so do those holding theirs.
func _separate(delta: float) -> void:
	for i: int in range(units.size()):
		var unit := units[i]
		if unit.target == null and not unit.mover.is_walking():
			continue
		if unit.order == PlayerUnit.Order.HOLD:
			continue
		var push := Vector3.ZERO
		for j: int in range(units.size()):
			if i == j:
				continue
			var offset := unit.position - units[j].position
			var room := unit.data.radius + units[j].data.radius
			if offset.length_squared() >= room * room:
				continue
			if offset.length_squared() < 0.0001:
				offset = Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
			push += offset.normalized()
		if push == Vector3.ZERO:
			continue
		var moved := unit.position + push.normalized() * SEPARATION_SPEED * delta
		# Leave the same room to buildings as the navmesh does.
		var margin := push.normalized() * 0.25
		if BuildGrid.is_free(BuildGrid.world_to_cell(moved + margin)):
			unit.position = moved


func _on_navmesh_updated() -> void:
	for unit: PlayerUnit in units:
		unit.needs_path = true


func _remove_dead() -> void:
	for i: int in range(units.size() - 1, -1, -1):
		var unit := units[i]
		if not unit.is_alive():
			units.remove_at(i)
			unit.target = null
			unit.prey = null
			unit.queued = []
			unit_lost.emit(unit)


# ---------------------------------------------------------------------------
# Drawing
# ---------------------------------------------------------------------------

func _build_mesh(data: UnitData) -> MultiMeshInstance3D:
	var capsule := CapsuleMesh.new()
	capsule.radius = data.radius
	capsule.height = data.height
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = capsule
	multimesh.instance_count = MAX_UNITS
	multimesh.visible_instance_count = 0
	var material := StandardMaterial3D.new()
	material.albedo_color = data.color
	var result := MultiMeshInstance3D.new()
	result.name = "UnitMesh_" + data.id
	result.multimesh = multimesh
	result.material_override = material
	add_child(result)
	return result


func _update_meshes(delta: float) -> void:
	var counts: Dictionary = {}
	for model: UnitModel in _models.values():
		model.begin()
	for unit: PlayerUnit in units:
		if unit.data.model != null:
			(_models[unit.data] as UnitModel).draw(unit, delta)
			continue
		var index: int = counts.get(unit.data, 0)
		var center := Terrain.lift(unit.position) + Vector3(0.0, unit.data.height * 0.5, 0.0)
		_meshes[unit.data].multimesh.set_instance_transform(
			index, Transform3D(Basis.looking_at(unit.mover.facing), center)
		)
		counts[unit.data] = index + 1
	for data: UnitData in _meshes:
		_meshes[data].multimesh.visible_instance_count = counts.get(data, 0)
	for model: UnitModel in _models.values():
		model.finish()
