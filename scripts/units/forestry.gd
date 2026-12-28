## Forestry — has woodcutters clear dense forest where the player wants it gone.
## Created by main.gd and added as a scene child (NOT an autoload).
##
## Forests are part of the defenses, so nobody touches them unasked. Putting the flag
## of a building that trains woodcutters on a dense forest tells its woodcutters to
## clear the forest around the flag. Putting it anywhere else stops them. Woodcutters can
## also be sent to a dense forest themselves, apart from their building. They start
## at the edges they can get to and work their way in.
class_name Forestry
extends Node

## The player has told woodcutters to clear the forest around a flag.
signal clearing_started(building: Node3D)
## Nothing is left to clear around a flag.
signal clearing_finished(building: Node3D)
## A cell of forest was cleared, which yielded this.
signal felled(position: Vector3, amounts: Dictionary)

## How far around the flag the forest is cleared, in cells.
const REACH: float = 4.5

## Seconds between two looks for work.
const THINK_INTERVAL: float = 0.25

## Cells a woodcutter checks for a way there each time it looks for work.
const CELLS_TRIED: int = 4


# Injected by main.gd before add_child.
var unit_manager: UnitManager = null
var training: Training = null

var _areas: Dictionary = {}      # instance id of the building -> cell of its flag
var _own_areas: Dictionary = {}  # PlayerUnit sent to a forest itself -> cell it was sent to
var _jobs: Dictionary = {}       # PlayerUnit -> the cell it is clearing
var _done: Dictionary = {}       # cell -> seconds of work done so far
var _next_tries: Dictionary = {} # PlayerUnit -> how many cells it found no way to
var _think_left: float = 0.0


func _ready() -> void:
	training.rally_moved.connect(_on_rally_moved)
	NavManager.navmesh_updated.connect(func() -> void: _next_tries.clear())


func _physics_process(delta: float) -> void:
	for unit: PlayerUnit in _jobs.keys():
		if not _jobs.has(unit):
			continue   # another one has just cleared its cell
		if not unit.is_alive():
			_jobs.erase(unit)
		elif _is_wanted(_jobs[unit], _area_of(unit)):
			_work(unit, delta)
		else:
			_end_job(unit)
	_think_left -= delta
	if _think_left <= 0.0:
		_think_left = THINK_INTERVAL
		_hand_out_work()


# ---------------------------------------------------------------------------
# Public queries
# ---------------------------------------------------------------------------

## True if a type of building trains units that clear forest.
static func trains_woodcutters(data: BuildingData) -> bool:
	var train := TrainAbility.of(data)
	return train != null and train.units.any(
		func(unit: UnitData) -> bool: return FellAbility.of(unit) != null)


## True while the forest around a building's flag is to be cleared.
func is_clearing(building: Node3D) -> bool:
	return _areas.has(building.get_instance_id())


## How many cells of forest are still to be cleared around a building's flag.
func cells_left(building: Node3D) -> int:
	return _cells_around(_area_around_flag(building.get_instance_id())).size()


func has_job(unit: PlayerUnit) -> bool:
	return _jobs.has(unit)


## True while a woodcutter is busy with forest that the player has sent it to itself.
func has_own_area(unit: PlayerUnit) -> bool:
	return _own_areas.has(unit)


## How many woodcutters a building has trained that are alive.
func woodcutters_of(building: Node3D) -> int:
	var id := building.get_instance_id()
	return unit_manager.units.filter(func(unit: PlayerUnit) -> bool:
		return unit.trainer_id == id and FellAbility.of(unit.data) != null).size()


## Hand the work of a building that is gone to the one put back in its place.
func change_trainer(old_id: int, building: Node3D) -> void:
	if _areas.has(old_id):
		_areas[building.get_instance_id()] = _areas[old_id]
		_areas.erase(old_id)


## Have woodcutters clear the dense forest around where they have been sent. If there is
## none, they walk there, and then go on with what their building's flag tells them.
## Returns true if there is forest to clear.
func order(woodcutters: Array[PlayerUnit], at: Vector3) -> bool:
	var cell := BuildGrid.world_to_cell(at)
	var is_forest := Terrain.is_fellable(cell)
	for unit: PlayerUnit in woodcutters:
		_jobs.erase(unit)
		_next_tries.erase(unit)
		_own_areas.erase(unit)
		if is_forest:
			_own_areas[unit] = cell
			unit.is_under_way = false   # the walk is part of the work
	_think_left = 0.0
	return is_forest


## Take woodcutters off their work, because the player ordered something else.
func dismiss(woodcutters: Array[PlayerUnit]) -> void:
	for unit: PlayerUnit in woodcutters:
		_jobs.erase(unit)
		_next_tries.erase(unit)
		_own_areas.erase(unit)


# ---------------------------------------------------------------------------
# Areas
# ---------------------------------------------------------------------------

func _on_rally_moved(building: Node3D, at: Vector3) -> void:
	if not trains_woodcutters(building.get_meta("building_data")):
		return
	# The flag calls all of them, wherever they were sent before.
	for unit: PlayerUnit in _own_areas.keys():
		if unit.trainer_id == building.get_instance_id():
			_own_areas.erase(unit)
	var cell := BuildGrid.world_to_cell(at)
	if Terrain.is_fellable(cell):
		_areas[building.get_instance_id()] = cell
		_next_tries.clear()
		clearing_started.emit(building)
	else:
		_areas.erase(building.get_instance_id())


## The cell around which a woodcutter clears the forest, or null.
func _area_of(unit: PlayerUnit) -> Variant:
	return _own_areas[unit] if _own_areas.has(unit) else _area_around_flag(unit.trainer_id)


## The same for a building. Null once it has been removed.
func _area_around_flag(trainer_id: int) -> Variant:
	return _areas.get(trainer_id) if is_instance_id_valid(trainer_id) else null


## The cells to clear around a cell. None around null.
func _cells_around(middle: Variant) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if middle == null:
		return result
	var around := Rect2i(middle, Vector2i.ONE).grow(ceili(REACH))
	for x: int in range(around.position.x, around.end.x):
		for y: int in range(around.position.y, around.end.y):
			if _is_wanted(Vector2i(x, y), middle):
				result.append(Vector2i(x, y))
	return result


func _is_wanted(cell: Vector2i, middle: Variant) -> bool:
	return (
		middle != null and Vector2(cell - middle).length() <= REACH and Terrain.is_fellable(cell)
	)


# ---------------------------------------------------------------------------
# Working
# ---------------------------------------------------------------------------

func _work(unit: PlayerUnit, delta: float) -> void:
	var cell: Vector2i = _jobs[unit]
	var skill := FellAbility.of(unit.data)
	if _distance_to_cell(unit.position, cell) <= skill.reach:
		unit_manager.hold(unit)
		unit.mover.face(BuildGrid.cell_to_world_center(cell, Vector2i.ONE) - unit.position)
		unit.show_work()
		_done[cell] = _done.get(cell, 0.0) + skill.power * delta
		if _done[cell] >= Terrain.fellable_at(cell).work:
			_fell(cell)
	elif not unit.needs_path and not unit.mover.is_walking():
		# The way was closed.
		_next_tries[unit] = _next_tries.get(unit, 0) + 1
		_end_job(unit)


func _fell(cell: Vector2i) -> void:
	var amounts := Terrain.fellable_at(cell).yields
	_done.erase(cell)
	Terrain.clear([cell])
	Economy.add(amounts)
	felled.emit(BuildGrid.cell_to_world_center(cell, Vector2i.ONE), amounts)
	for unit: PlayerUnit in _jobs.keys():
		if _jobs[unit] == cell:
			_end_job(unit)
	_think_left = 0.0


func _end_job(unit: PlayerUnit) -> void:
	_jobs.erase(unit)
	unit_manager.release(unit)


## Give every woodcutter without a job a cell of its own area, or else its building's.
func _hand_out_work() -> void:
	for unit: PlayerUnit in _own_areas.keys():
		if not unit.is_alive():
			_own_areas.erase(unit)
		elif not _jobs.has(unit):
			var cells := _cells_around(_own_areas[unit])
			if cells.is_empty():
				_own_areas.erase(unit)
			else:
				_find_job(unit, cells)
	for trainer_id: int in _areas.keys():
		if not is_instance_id_valid(trainer_id):
			continue   # it may still be put back
		var cells := _cells_around(_areas[trainer_id])
		if cells.is_empty():
			_areas.erase(trainer_id)
			clearing_finished.emit(instance_from_id(trainer_id) as Node3D)
			continue
		for unit: PlayerUnit in unit_manager.units:
			if (
				unit.trainer_id == trainer_id and unit.takes_work() and not _jobs.has(unit)
				and not _own_areas.has(unit)
				and FellAbility.of(unit.data) != null
			):
				_find_job(unit, cells)
	for unit: PlayerUnit in _next_tries.keys():
		if not unit.is_alive():
			_next_tries.erase(unit)


## The nearest cell it can get to, of those that the fewest others are clearing.
func _find_job(unit: PlayerUnit, cells: Array[Vector2i]) -> void:
	var crowds: Dictionary = {}
	for cell: Vector2i in _jobs.values():
		crowds[cell] = crowds.get(cell, 0) + 1
	var open: Array[Dictionary] = []
	for cell: Vector2i in cells:
		var stand := _stand_beside(cell, unit.position)
		if stand != cell:
			open.append({
				"cell": cell, "stand": stand, "crowd": crowds.get(cell, 0),
				"distance": _distance_to_cell(unit.position, cell),
			})
	if open.is_empty():
		return
	open.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.crowd != b.crowd:
			return a.crowd < b.crowd
		if a.distance != b.distance:
			return a.distance < b.distance
		return a.cell < b.cell)
	# Go on where the last look ended, so that every cell gets its turn.
	var first: int = _next_tries.get(unit, 0)
	for i: int in range(mini(CELLS_TRIED, open.size())):
		var choice := open[(first + i) % open.size()]
		var stand := BuildGrid.cell_to_world_center(choice.stand, Vector2i.ONE)
		if _distance_to_cell(unit_manager.end_of_way(unit, stand), choice.cell) <= FellAbility.of(unit.data).reach:
			_jobs[unit] = choice.cell
			_next_tries.erase(unit)
			unit_manager.send(unit, stand)
			return
	_next_tries[unit] = first + CELLS_TRIED


## The free cell beside a cell that is nearest to a spot, or the cell itself if there
## is none.
func _stand_beside(cell: Vector2i, from: Vector3) -> Vector2i:
	var best := cell
	var best_distance := INF
	for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if not BuildGrid.is_free(cell + side):
			continue
		var distance := _distance_to_cell(from, cell + side)
		if distance < best_distance:
			best = cell + side
			best_distance = distance
	return best


static func _distance_to_cell(at: Vector3, cell: Vector2i) -> float:
	var spot := Vector2(at.x, at.z)
	return spot.distance_to(spot.clamp(Vector2(cell), Vector2(cell + Vector2i.ONE)))


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

func save(links: SaveLinks) -> Dictionary:
	var areas: Dictionary = {}
	for id: int in _areas:
		if links.number_of_id(id) != SaveLinks.NONE:
			areas[links.number_of_id(id)] = _areas[id]
	return {
		"areas": areas, "own_areas": links.numbered(_own_areas), "jobs": links.numbered(_jobs),
		"done": _done,
	}


func restore(saved: Dictionary, links: SaveLinks) -> void:
	for number: int in saved["areas"]:
		_areas[links.id_of(number)] = saved["areas"][number]
	_own_areas = links.with_things(saved["own_areas"])
	_jobs = links.with_things(saved["jobs"])
	_done = saved["done"]
