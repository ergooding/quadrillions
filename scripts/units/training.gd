## Training — the queue and the rally flag of every building that trains units.
## Created by main.gd and added as a scene child (NOT an autoload). Orders can be
## given while the game is paused; only the training itself waits.
## It also counts the population: units, and those in training.
class_name Training
extends Node

## Emitted when a building's flag has been put somewhere else.
signal rally_moved(building: Node3D, at: Vector3)

## Emitted when a unit that was trained and paid for comes out, after unit_came_out.
signal unit_trained(unit: PlayerUnit)
## Emitted when a unit comes out of a building, trained there or not.
signal unit_came_out(building: Node3D, unit: PlayerUnit)

## How far from the front of a building its flag starts out.
const RALLY_DISTANCE: float = 2.5


## A building that trains units.
class Trainer:
	var building: Node3D
	var footprint: Rect2i
	var rally: Vector3
	var queue: Array[UnitData] = []
	## Seconds left for the first in the queue.
	var time_left: float = 0.0


# Injected by main.gd before add_child.
var unit_manager: UnitManager = null

var _trainers: Dictionary = {}   # building node -> Trainer


func _ready() -> void:
	BuildGrid.building_registered.connect(_on_building_registered)
	BuildGrid.building_destroyed.connect(_on_building_destroyed)
	BuildGrid.building_settled.connect(_on_building_settled)


func _process(delta: float) -> void:
	for trainer: Trainer in _trainers.values():
		if trainer.queue.is_empty():
			continue
		trainer.time_left = maxf(
			trainer.time_left - delta * Progress.factor(StatBonus.Stat.TRAIN_SPEED), 0.0
		)
		if trainer.time_left <= 0.0:
			_finish(trainer)
	count_population()


## Let out every unit in training now, also while paused. For DebugMode. Units wait inside a
## building that walks or is built in on all sides, as they always do.
func finish_all() -> void:
	for trainer: Trainer in _trainers.values():
		for i: int in range(trainer.queue.size()):
			trainer.time_left = 0.0
			_finish(trainer)


## Tell Economy how much of the supplies all units take up, and what they cost to keep. Those in
## training cost no upkeep yet.
func count_population() -> void:
	var population := 0
	var upkeep: Dictionary = {}
	for unit: PlayerUnit in unit_manager.units:
		if unit.is_double:
			continue
		population += unit.data.population
		var ability := UpkeepAbility.of(unit.data)
		if ability != null:
			upkeep = Economy.sum(upkeep, ability.per_minute)
	for trainer: Trainer in _trainers.values():
		for data: UnitData in trainer.queue:
			population += data.population
	Economy.set_supplies_used(population)
	Economy.set_unit_upkeep(upkeep)


# ---------------------------------------------------------------------------
# Orders
# ---------------------------------------------------------------------------

## Pay for a unit and put it in a building's queue. Returns why that is not
## possible, or "".
func order(building: Node3D, data: UnitData) -> String:
	var trainer: Trainer = _trainers.get(building)
	if trainer == null:
		return "That building can't train units."
	if Progress.problem(data) != "":
		return Progress.problem(data)
	if trainer.queue.size() >= TrainAbility.of(building.get_meta("building_data")).queue_size:
		return "The queue is full."
	if _total_units() >= UnitManager.MAX_UNITS:
		return "You can't have more than %d units." % UnitManager.MAX_UNITS
	if not Economy.can_support(data.population):
		return "Not enough supplies. Build a Habitat or upgrade the Town Hall."
	var missing := Economy.missing(data.cost)
	if not Economy.try_spend(data.cost):
		return "Not enough %s. A %s costs %s." % [
			" or ".join(missing), data.display_name, Economy.describe(data.cost)
		]
	trainer.queue.append(data)
	if trainer.queue.size() == 1:
		trainer.time_left = data.train_time
	count_population()
	return ""


## Take a unit out of a building's queue and give back what it cost.
func cancel(building: Node3D, index: int) -> void:
	var trainer: Trainer = _trainers.get(building)
	if trainer == null or index >= trainer.queue.size():
		return
	Economy.gain_from(building, trainer.queue[index].cost)
	trainer.queue.remove_at(index)
	if index == 0:
		_start_next(trainer)
	count_population()


## Stop using a building the player demolished. Gives back what its queue cost,
## and returns those amounts.
func close(building: Node3D) -> Dictionary:
	var refund: Dictionary = {}
	for data: UnitData in queue_of(building):
		refund = Economy.sum(refund, data.cost)
	Economy.gain_from(building, refund)
	_trainers.erase(building)
	count_population()
	return refund


## Units waiting in a building, the one in training first.
func queue_of(building: Node3D) -> Array[UnitData]:
	var trainer: Trainer = _trainers.get(building)
	var none: Array[UnitData] = []
	return none if trainer == null else trainer.queue


## Every building that is training a unit.
func busy_buildings() -> Array:
	return _trainers.keys().filter(
		func(building: Node3D) -> bool: return not _trainers[building].queue.is_empty())


## Seconds until the building's next unit is done.
func time_left(building: Node3D) -> float:
	var trainer: Trainer = _trainers.get(building)
	return 0.0 if trainer == null else trainer.time_left


## Where the building's units gather.
func rally_of(building: Node3D) -> Vector3:
	var trainer: Trainer = _trainers.get(building)
	return building.position if trainer == null else trainer.rally


## Move a building's flag. Only units that it trains from now on go there.
func set_rally(building: Node3D, at: Vector3) -> void:
	var trainer: Trainer = _trainers.get(building)
	if trainer == null:
		return
	trainer.rally = _on_map(at)
	rally_moved.emit(building, trainer.rally)


# ---------------------------------------------------------------------------
# Training
# ---------------------------------------------------------------------------

func _finish(trainer: Trainer) -> void:
	if BuildGrid.is_walking(trainer.building):
		return   # the unit gets out once the building stands
	var exit := _exit_cell(trainer)
	if not BuildGrid.contains(exit):
		return   # built in on all sides, so the unit waits inside
	unit_trained.emit(_spawn(trainer, trainer.queue.pop_front(), exit))
	_start_next(trainer)


## Let a unit out of a building that it didn't have to train or pay for. Returns false if
## there is no way out now.
func let_out(building: Node3D, data: UnitData) -> bool:
	var trainer: Trainer = _trainers.get(building)
	if trainer == null or BuildGrid.is_walking(building):
		return false
	var exit := _exit_cell(trainer)
	if not BuildGrid.contains(exit):
		return false
	_spawn(trainer, data, exit)
	count_population()
	return true


func _spawn(trainer: Trainer, data: UnitData, exit: Vector2i) -> PlayerUnit:
	var unit := unit_manager.spawn(
		data, BuildGrid.cell_to_world_center(exit, Vector2i.ONE), trainer.building, trainer.rally
	)
	unit_came_out.emit(trainer.building, unit)
	return unit


func _start_next(trainer: Trainer) -> void:
	trainer.time_left = 0.0 if trainer.queue.is_empty() else trainer.queue[0].train_time


## The free cell beside a building that is nearest to its flag, or one off the
## map if there is none.
func _exit_cell(trainer: Trainer) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_distance := INF
	var around := trainer.footprint.grow(1)
	for x: int in range(around.position.x, around.end.x):
		for y: int in range(around.position.y, around.end.y):
			var cell := Vector2i(x, y)
			# Corners only touch the building, and may be closed off from it.
			var beside := (
				(x >= trainer.footprint.position.x and x < trainer.footprint.end.x)
				or (y >= trainer.footprint.position.y and y < trainer.footprint.end.y)
			)
			if not beside or not BuildGrid.is_free(cell):
				continue
			var center := BuildGrid.cell_to_world_center(cell, Vector2i.ONE)
			var distance := center.distance_squared_to(trainer.rally)
			if distance < best_distance:
				best_distance = distance
				best = cell
	return best


func _total_units() -> int:
	var total := unit_manager.units.size()
	for trainer: Trainer in _trainers.values():
		total += trainer.queue.size()
	return total


func _on_map(at: Vector3) -> Vector3:
	var edge := BuildGrid.GRID_SIZE - 0.5
	return Vector3(clampf(at.x, 0.5, edge), 0.0, clampf(at.z, 0.5, edge))


func _on_building_registered(building: Node3D, data: BuildingData, cell: Vector2i) -> void:
	if TrainAbility.of(data) == null:
		return
	var trainer := Trainer.new()
	trainer.building = building
	trainer.footprint = Rect2i(cell, BuildGrid.size_of(building))
	trainer.rally = _on_map(
		building.position + BuildingData.ahead(BuildGrid.facing_of(building))
		* (data.footprint.y * 0.5 + RALLY_DISTANCE)
	)
	_trainers[building] = trainer


func _on_building_settled(building: Node3D, _data: BuildingData, cell: Vector2i) -> void:
	if _trainers.has(building):
		_trainers[building].footprint = Rect2i(cell, BuildGrid.size_of(building))


func _on_building_destroyed(building: Node3D, _data: BuildingData) -> void:
	_trainers.erase(building)


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

func save(links: SaveLinks) -> Dictionary:
	var result: Dictionary = {}
	for trainer: Trainer in _trainers.values():
		result[links.number_of(trainer.building)] = {
			"rally": trainer.rally, "queue": SaveLinks.paths_of(trainer.queue),
			"time_left": trainer.time_left,
		}
	return result


## The units know their posts themselves, so moving the flags leaves them alone.
func restore(saved: Dictionary, links: SaveLinks) -> void:
	for number: int in saved:
		var trainer: Trainer = _trainers.get(links.building(number))
		if trainer != null:
			trainer.rally = saved[number]["rally"]
			trainer.queue.assign(SaveLinks.all_at(saved[number]["queue"]))
			trainer.time_left = saved[number]["time_left"]
	count_population()
