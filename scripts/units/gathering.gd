## Gathering — has units bring in resources from the deposits on the map.
## Created by main.gd and added as a scene child (NOT an autoload).
##
## A building with an ExtractAbility is a node. Its gatherers go to the deposit with the
## shortest way from the node, however far that is, work there until they have a full batch,
## and carry it back. Every gatherer takes a cell of its own, so the more there are, the
## farther they go. What they take is gone from the deposit, and an empty cell from the map.
##
## Gatherers without a node, because it is gone, work for the nearest other one. A new node
## takes one of them in rather than bring another for free.
##
## Orders of the player come first, and so does Forestry for woodcutters.
class_name Gathering
extends Node

## Emitted when there is nothing left to gather around a node.
signal used_up(node: Node3D)

## Emitted when a gatherer has brought a batch to its node.
signal delivered(node: Node3D)

## How far around a node its deposits are counted, in cells.
const NEARBY: int = 18
const SIZE: int = BuildGrid.GRID_SIZE

## Seconds between two looks for work.
const THINK_INTERVAL: float = 0.25

## Seconds between two counts of what is left around the nodes.
const COUNT_INTERVAL: float = 1.0

## Seconds before a gatherer that found no way tries again.
const WAIT: float = 2.0

## What a step to the next cell counts for in _search, straight and diagonal.
const STRAIGHT: int = 2
const DIAGONAL: int = 3
## And a ride on an elevator, with the wait.
const RIDE: int = 18
const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]


## A deposit that a gatherer can work on.
class Patch:
	var cell: Vector2i
	## The free cell beside it to stand on.
	var stand: Vector2i
	## How far the way there from the node is, in cells.
	var distance: float


## What a gatherer is doing.
class Job:
	var node: Node3D
	## Null if it only has something to bring back.
	var patch: Patch
	var is_returning: bool = false
	## Seconds it has worked on this batch.
	var done: float = 0.0


# Injected by main.gd before add_child.
var unit_manager: UnitManager = null
var training: Training = null
var forestry: Forestry = null

## True if a new node brings its gatherer. Not for one from a saved game, where the gatherer is
## among the units.
var brings_gatherers: bool = true

var _nodes: Dictionary = {}    # building that stands -> its ExtractAbility
var _jobs: Dictionary = {}     # PlayerUnit -> Job
var _loads: Dictionary = {}    # PlayerUnit -> what it carries, as resource id -> amount
var _spots: Dictionary = {}    # PlayerUnit -> the deposit the player sent it to
var _claimed: Dictionary = {}  # cell -> the PlayerUnit that works there
var _waits: Dictionary = {}    # PlayerUnit -> seconds until it looks for work again
var _due: Dictionary = {}      # node that is built in -> UnitData that can't get out yet
var _found: Dictionary = {}    # what _patch_near was asked -> its answer, while it holds
## Resource id -> 1 for every cell with a deposit of it, for Flood.
var _deposits: Dictionary = {}
var _left_near: Dictionary = {}   # node -> what is left around it, counted a moment ago
var _told: Dictionary = {}     # node with nothing left around it -> true
var _count_left: float = 0.0
var _think_left: float = 0.0


func _ready() -> void:
	BuildGrid.building_registered.connect(_on_building_registered)
	BuildGrid.building_upgraded.connect(_on_building_upgraded)
	BuildGrid.building_lifted.connect(
		func(building: Node3D, _data: BuildingData) -> void: _nodes.erase(building))
	BuildGrid.building_settled.connect(
		func(building: Node3D, data: BuildingData, _cell: Vector2i) -> void:
			_add_node(building, data))
	BuildGrid.building_unregistered.connect(_on_building_unregistered)
	BuildGrid.buildings_changed.connect(func() -> void: _found.clear())
	Terrain.cleared.connect(_on_cleared)
	NavManager.navmesh_updated.connect(func() -> void: _waits.clear())


func _physics_process(delta: float) -> void:
	for unit: PlayerUnit in _jobs.keys():
		_work(unit, delta)
	_count_left -= delta
	if _count_left <= 0.0:
		_count_left = COUNT_INTERVAL
		_count_what_is_left()
	_think_left -= delta
	if _think_left <= 0.0:
		_think_left = THINK_INTERVAL
		_let_out_due()
		_forget_dead()
		_hand_out_work()


# ---------------------------------------------------------------------------
# Public queries
# ---------------------------------------------------------------------------

## Every building with gatherers that stands.
func nodes() -> Array:
	return _nodes.keys()


## How much of its resource is left around a node.
func left_near(node: Node3D) -> int:
	if not _left_near.has(node):
		_left_near[node] = left_around(
			(_nodes[node] as ExtractAbility).resource, BuildGrid.footprint_of(node))
	return _left_near[node]


## How much of a resource is left around some cells.
func left_around(resource: String, cells: Rect2i) -> int:
	var result := 0
	var map := Terrain.map
	var around := cells.grow(NEARBY).intersection(
		Rect2i(0, 0, BuildGrid.GRID_SIZE, BuildGrid.GRID_SIZE))
	for y: int in range(around.position.y, around.end.y):
		for x: int in range(around.position.x, around.end.x):
			var i := y * BuildGrid.GRID_SIZE + x
			if map.amounts[i] > 0 and map.deposits[map.deposit_of[i]].resource == resource:
				result += map.amounts[i]
	return result


## Where the first gatherer of a building placed on some cells would work, or null if none
## could get to a deposit from there.
func first_patch(data: BuildingData, area: Rect2i) -> Patch:
	return _patch_near(ExtractAbility.of(data).resource, area)


## What the gatherer that comes with a building would bring in a minute, if the building were
## placed on some cells. Empty if it can't get to any deposit.
func expected_at(data: BuildingData, area: Rect2i) -> Dictionary:
	var extract := ExtractAbility.of(data)
	if extract == null or extract.worker == null:
		return {}
	var patch := first_patch(data, area)
	if patch == null:
		return {}
	return {extract.resource: roundi(_per_minute(extract.worker, patch, null))}


## What the gatherers of a node bring in a minute, as they work now.
func income_of(node: Node3D) -> Dictionary:
	if not _nodes.has(node):
		return {}
	var total := 0.0
	for unit: PlayerUnit in _jobs:
		var job: Job = _jobs[unit]
		if job.node == node and job.patch != null:
			total += _per_minute(unit.data, job.patch, node)
	return {(_nodes[node] as ExtractAbility).resource: roundi(total)}


## Seconds that a unit takes for a batch as things are, or 0 if it doesn't gather.
func work_time_of(unit: PlayerUnit) -> float:
	return 0.0 if GatherAbility.of(unit.data) == null else _work_time(unit.data, _node_of(unit))


## The gatherers that belong to a building, or work for it because theirs is gone.
func gatherers_of(node: Node3D) -> Array[PlayerUnit]:
	return unit_manager.units.filter(func(unit: PlayerUnit) -> bool:
		return GatherAbility.of(unit.data) != null and _node_of(unit) == node)


## The deposits that the gatherers of a node work on.
func cells_of(node: Node3D) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for job: Job in _jobs.values():
		if job.node == node and job.patch != null:
			result.append(job.patch.cell)
	return result


## What a gatherer is doing, or null.
func job_of(unit: PlayerUnit) -> Job:
	return _jobs.get(unit)


## What every gatherer that has something carries, as PlayerUnit -> resource id -> amount.
func loads() -> Dictionary:
	return _loads


## Send gatherers to a deposit. They go on there, on the cells nearest to it, and bring what
## they gather to their node. Returns true if there is something for them to gather.
func order(gatherers: Array[PlayerUnit], at: Vector3) -> bool:
	var cell := BuildGrid.world_to_cell(at)
	var is_work := false
	for unit: PlayerUnit in gatherers:
		_drop(unit)
		_spots.erase(unit)
		if _is_deposit(cell, GatherAbility.of(unit.data).resource) and _node_of(unit) != null:
			_spots[unit] = cell
			unit.is_under_way = false   # the walk is part of the work
			is_work = true
	_think_left = 0.0
	return is_work


## Take gatherers off their work, because the player ordered something else. They keep what
## they carry.
func dismiss(gatherers: Array[PlayerUnit]) -> void:
	for unit: PlayerUnit in gatherers:
		_drop(unit)
		_spots.erase(unit)


# ---------------------------------------------------------------------------
# Working
# ---------------------------------------------------------------------------

func _work(unit: PlayerUnit, delta: float) -> void:
	var job: Job = _jobs[unit]
	if not unit.is_alive() or not unit.has_task or forestry.has_job(unit):
		_drop(unit)   # dead, or somebody else has sent it elsewhere
		return
	if unit.flight != null:
		return
	if not _nodes.has(job.node):
		_end_job(unit)
		return
	var skill := GatherAbility.of(unit.data)
	if job.is_returning:
		if BuildGrid.distance_to_building(job.node, unit.position) <= skill.reach:
			_deliver(unit)
		elif _is_stuck(unit):
			_give_up(unit)
		return
	if not _is_deposit(job.patch.cell, skill.resource):
		_end_job(unit)   # it was cleared or built over
	elif _is_at_patch(unit, job):
		unit_manager.hold(unit)
		unit.mover.face(BuildGrid.cell_to_world_center(job.patch.cell, Vector2i.ONE) - unit.position)
		unit.show_work()
		job.done += delta
		if job.done >= _work_time(unit.data, job.node):
			# The last batch of a cell may be smaller.
			_loads[unit] = {skill.resource: Terrain.gather(job.patch.cell, skill.batch)}
			if not _bring_back(unit, job):
				_give_up(unit)
	elif _is_stuck(unit):
		_give_up(unit)


## A gatherer walks up to its spot before it starts, rather than stop where it can just reach
## the deposit. So it can be jostled a little without losing it.
func _is_at_patch(unit: PlayerUnit, job: Job) -> bool:
	var has_got_there := job.done > 0.0 or _is_stuck(unit)
	return has_got_there and (
		_distance_to_cell(unit.position, job.patch.cell) <= GatherAbility.of(unit.data).reach)


## Returns false if there is no way to the node.
func _bring_back(unit: PlayerUnit, job: Job) -> bool:
	# To the very spot where the way ends. Around a node that is nearly walled in, the free
	# cell nearest to it can be on the wrong side of a wall.
	var end := unit_manager.end_of_way(unit, job.node.position)
	if BuildGrid.distance_to_building(job.node, end) > GatherAbility.of(unit.data).reach:
		return false
	job.is_returning = true
	unit_manager.send(unit, end)
	return true


func _deliver(unit: PlayerUnit) -> void:
	var node: Node3D = _jobs[unit].node
	Economy.deliver(node, _loads[unit])
	delivered.emit(node)
	_loads.erase(unit)
	_drop(unit)
	if not unit.takes_work() or not _find_job(unit):
		unit_manager.release(unit)


## True if it doesn't walk any more: it is there, or something was built in its way.
func _is_stuck(unit: PlayerUnit) -> bool:
	return not unit.needs_path and not unit.mover.is_walking()


func _give_up(unit: PlayerUnit) -> void:
	_end_job(unit)
	_waits[unit] = WAIT


func _end_job(unit: PlayerUnit) -> void:
	_drop(unit)
	unit_manager.release(unit)


## Forget the job of a gatherer, and let others have its deposit.
func _drop(unit: PlayerUnit) -> void:
	var job: Job = _jobs.get(unit)
	if job != null and job.patch != null:
		_claimed.erase(job.patch.cell)
		_found.clear()
	_jobs.erase(unit)


func _hand_out_work() -> void:
	for unit: PlayerUnit in _waits.keys():
		_waits[unit] -= THINK_INTERVAL
		if _waits[unit] <= 0.0:
			_waits.erase(unit)
	for unit: PlayerUnit in unit_manager.units:
		if (
			GatherAbility.of(unit.data) != null and unit.takes_work()
			and not _jobs.has(unit) and not _waits.has(unit) and not forestry.has_job(unit)
			and not _find_job(unit)
		):
			_waits[unit] = WAIT


## Have a gatherer bring back what it carries, or gather more. Returns false if it can't.
func _find_job(unit: PlayerUnit) -> bool:
	var node := _node_of(unit)
	if node == null:
		return false
	var job := Job.new()
	job.node = node
	var skill := GatherAbility.of(unit.data)
	if _loads.has(unit):
		if not _bring_back(unit, job):
			return false
		_jobs[unit] = job
		return true
	if _spots.has(unit):
		job.patch = _patch_near(skill.resource, Rect2i(_spots[unit], Vector2i.ONE), true)
		if not _can_get_to(unit, job.patch):
			_spots.erase(unit)
			job.patch = null
		else:
			# From where it was sent, but it has to walk from the node.
			job.patch.distance = BuildGrid.distance_to_building(
				node, BuildGrid.cell_to_world_center(job.patch.stand, Vector2i.ONE))
	if job.patch == null:
		job.patch = _patch_near(skill.resource, BuildGrid.footprint_of(node))
		if not _can_get_to(unit, job.patch):
			return false
	_jobs[unit] = job
	_claimed[job.patch.cell] = unit
	_found.clear()
	unit_manager.send(unit, BuildGrid.cell_to_world_center(job.patch.stand, Vector2i.ONE))
	return true


func _can_get_to(unit: PlayerUnit, patch: Patch) -> bool:
	if patch == null:
		return false
	var stand := BuildGrid.cell_to_world_center(patch.stand, Vector2i.ONE)
	return (
		_distance_to_cell(unit_manager.end_of_way(unit, stand), patch.cell)
		<= GatherAbility.of(unit.data).reach
	)


func _count_what_is_left() -> void:
	_left_near.clear()
	for node: Node3D in _nodes:
		if left_near(node) > 0:
			_told.erase(node)
		elif not _told.has(node):
			_told[node] = true
			used_up.emit(node)


func _forget_dead() -> void:
	for about: Dictionary in [_loads, _spots, _waits]:
		for unit: PlayerUnit in about.keys():
			if not unit.is_alive():
				about.erase(unit)


# ---------------------------------------------------------------------------
# Nodes
# ---------------------------------------------------------------------------

## The node a gatherer works for: the one it came from, or else the nearest. Null if there
## is none.
func _node_of(unit: PlayerUnit) -> Node3D:
	var resource := GatherAbility.of(unit.data).resource
	var best: Node3D = null
	var best_distance := INF
	for node: Node3D in _nodes:
		if (_nodes[node] as ExtractAbility).resource != resource:
			continue
		if node.get_instance_id() == unit.trainer_id:
			return node
		var distance := unit.position.distance_squared_to(node.position)
		if distance < best_distance:
			best_distance = distance
			best = node
	return best


func _add_node(building: Node3D, data: BuildingData) -> void:
	var extract := ExtractAbility.of(data)
	if extract != null:
		_nodes[building] = extract


func _on_building_registered(building: Node3D, data: BuildingData, _cell: Vector2i) -> void:
	_add_node(building, data)
	var extract := ExtractAbility.of(data)
	if extract == null or extract.worker == null or not brings_gatherers:
		return
	var homeless := _nearest_homeless(extract.worker, building.position)
	if homeless != null:
		homeless.trainer_id = building.get_instance_id()
	elif not training.let_out(building, extract.worker):
		_due[building] = extract.worker


func _on_building_upgraded(building: Node3D, _old: BuildingData, data: BuildingData) -> void:
	if _nodes.erase(building):
		_add_node(building, data)


func _on_building_unregistered(building: Node3D, _data: BuildingData) -> void:
	_nodes.erase(building)
	_left_near.erase(building)
	_told.erase(building)
	_due.erase(building)


## The nearest gatherer of a type whose own building is gone, or null.
func _nearest_homeless(type: UnitData, to: Vector3) -> PlayerUnit:
	var homes: Dictionary = {}
	for node: Node3D in _nodes:
		homes[node.get_instance_id()] = true
	var best: PlayerUnit = null
	for unit: PlayerUnit in unit_manager.units:
		if unit.data != type or not unit.is_alive() or homes.has(unit.trainer_id):
			continue
		if best == null or (
			unit.position.distance_squared_to(to) < best.position.distance_squared_to(to)
		):
			best = unit
	return best


## Those that came with a node that was built in on all sides.
func _let_out_due() -> void:
	for node: Node3D in _due.keys():
		if training.let_out(node, _due[node]):
			_due.erase(node)


# ---------------------------------------------------------------------------
# Deposits
# ---------------------------------------------------------------------------

## What a gatherer brings in a minute from a deposit to a node, or to a new one if it is null.
func _per_minute(data: UnitData, patch: Patch, node: Node3D) -> float:
	var skill := GatherAbility.of(data)
	var walk := 2.0 * patch.distance / MoveAbility.of(data).speed
	return (
		skill.batch * Progress.factor(StatBonus.Stat.EXTRACTION) * 60.0
		/ (_work_time(data, node) + walk)
	)


## Seconds that a gatherer takes for a batch when it works for a node, or for a new one if it
## is null.
static func _work_time(data: UnitData, node: Node3D) -> float:
	var faster := 1.0 if node == null else Improvements.gather_factor_of(node)
	return GatherAbility.of(data).work_time / faster


func _is_deposit(cell: Vector2i, resource: String) -> bool:
	return Terrain.map.resource_at(cell) == resource and not BuildGrid.is_occupied(cell)


## The deposit nobody works on that is the shortest walk from an area, or null. The area is
## a building, which nobody can walk through or gather from, or else open.
func _patch_near(resource: String, area: Rect2i, is_open: bool = false) -> Patch:
	var key := [resource, area, is_open]
	if not _found.has(key):
		_found[key] = _search(resource, area, is_open)
	return _found[key]


## Spread out from an area over the cells one can walk on, the nearest first, until there is
## a deposit beside one. Walls and cliffs are in the way as they are for the units.
func _search(resource: String, area: Rect2i, is_open: bool) -> Patch:
	var starts := PackedInt32Array()
	if is_open:
		var first := area.position
		if _is_deposit(first, resource) and not _claimed.has(first):
			for side: Vector2i in SIDES:
				if BuildGrid.is_free(first + side):
					return _make_patch(first, first + side, 0)
		starts.append(_number_of(first if BuildGrid.is_free(first) else BuildGrid.nearest_free_cell(first)))
	else:
		for x: int in range(area.position.x, area.end.x):
			starts.append(_number_of(Vector2i(x, area.position.y - 1)))
			starts.append(_number_of(Vector2i(x, area.end.y)))
		for y: int in range(area.position.y, area.end.y):
			starts.append(_number_of(Vector2i(area.position.x - 1, y)))
			starts.append(_number_of(Vector2i(area.end.x, y)))
	var rides := PackedInt32Array()
	for lift: Lift in NavManager.lifts:
		rides.append(_number_of(BuildGrid.world_to_cell(lift.foot)))
		rides.append(_number_of(BuildGrid.world_to_cell(lift.head)))
	if not _deposits.has(resource):
		_deposits[resource] = _deposits_of(resource)
	var taken := PackedInt32Array()
	for cell: Vector2i in _claimed:
		taken.append(_number_of(cell))
	var occupied := PackedInt32Array()
	for cell: Vector2i in BuildGrid.occupied_cells():
		occupied.append(_number_of(cell))
	var found := Flood.nearest(
		SIZE, BuildGrid.closed_ground, occupied, _deposits[resource], taken, starts,
		Rect2i() if is_open else area, rides, PackedInt32Array([STRAIGHT, DIAGONAL, RIDE]))
	if found.is_empty():
		return null
	return _make_patch(_cell_of(found[0]), _cell_of(found[1]), found[2])


## 1 for every cell with a deposit of a resource.
func _deposits_of(resource: String) -> PackedByteArray:
	var result := PackedByteArray()
	result.resize(SIZE * SIZE)
	for i: int in range(SIZE * SIZE):
		if Terrain.map.resource_at(_cell_of(i)) == resource:
			result[i] = 1
	return result


func _on_cleared(cells: Array[Vector2i]) -> void:
	_found.clear()
	for resource: String in _deposits:
		for cell: Vector2i in cells:
			_deposits[resource][_number_of(cell)] = (
				1 if Terrain.map.resource_at(cell) == resource else 0)


## Cells as Flood counts them, row by row, or -1 off the map.
static func _number_of(cell: Vector2i) -> int:
	return cell.y * SIZE + cell.x if BuildGrid.contains(cell) else -1


static func _cell_of(number: int) -> Vector2i:
	return Vector2i(number % SIZE, number / SIZE)


static func _make_patch(cell: Vector2i, stand: Vector2i, walked: int) -> Patch:
	var patch := Patch.new()
	patch.cell = cell
	patch.stand = stand
	patch.distance = float(walked) / STRAIGHT
	return patch


static func _distance_to_cell(at: Vector3, cell: Vector2i) -> float:
	var spot := Vector2(at.x, at.z)
	return spot.distance_to(spot.clamp(Vector2(cell), Vector2(cell + Vector2i.ONE)))


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

func save(links: SaveLinks) -> Dictionary:
	var jobs: Dictionary = {}
	for unit: PlayerUnit in _jobs:
		var job: Job = _jobs[unit]
		if links.number_of(unit) == SaveLinks.NONE or links.number_of(job.node) == SaveLinks.NONE:
			continue
		jobs[links.number_of(unit)] = {
			"node": links.number_of(job.node), "is_returning": job.is_returning, "done": job.done,
			"patch": {} if job.patch == null else SaveLinks.pick(
				job.patch, [&"cell", &"stand", &"distance"]),
		}
	var due: Dictionary = {}
	for node: Node3D in _due:
		due[links.number_of(node)] = SaveLinks.path_of(_due[node])
	return {
		"jobs": jobs, "loads": links.numbered(_loads), "spots": links.numbered(_spots),
		"due": due, "told": links.numbered(_told),
	}


func restore(saved: Dictionary, links: SaveLinks) -> void:
	brings_gatherers = true
	for number: int in saved["jobs"]:
		var row: Dictionary = saved["jobs"][number]
		var job := Job.new()
		job.node = links.building(row["node"])
		job.is_returning = row["is_returning"]
		job.done = row["done"]
		if not row["patch"].is_empty():
			job.patch = Patch.new()
			SaveLinks.put(job.patch, [&"cell", &"stand", &"distance"], row["patch"])
			_claimed[job.patch.cell] = links.unit(number)
		_jobs[links.unit(number)] = job
	_loads = links.with_things(saved["loads"])
	_spots = links.with_things(saved["spots"])
	for number: int in saved["due"]:
		_due[links.building(number)] = SaveLinks.data_at(saved["due"][number]) as UnitData
	_told = links.with_things(saved["told"])
