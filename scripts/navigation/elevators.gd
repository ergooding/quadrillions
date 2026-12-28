## Elevators — carries the player's units up and down cliffs, for buildings with an
## ElevatorAbility. Created by main.gd and added as a scene child (NOT an autoload).
##
## An elevator works while there is open ground at its foot and on top of the cliff. Then it is a
## Lift that NavManager leads ways over. Whoever comes to one end waits there until UnitManager
## hands it over with wait, and is moved by this from boarding until it has got off.
class_name Elevators
extends Node

enum State { IDLE, LOADING, RIDING, UNLOADING }

## How fast they walk on and off, in world units per second.
const WALK_SPEED: float = 2.6
## Whoever isn't in place after this many seconds is put there.
const PATIENCE: float = 5.0
## Ground on top is at least this much higher, in world units.
const LEAST_RISE: float = 1.5
## One gets on at the foot from ground that isn't further up or down than this.
const STEP: float = 0.8
## How far from the middle of the platform they stand.
const ROOM: float = 0.7
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]


## What one unit does at an elevator.
class Ride:
	var lift: Lift
	var is_going_up: bool
	## False while it still waits. It can be sent elsewhere until then.
	var is_aboard: bool = false
	## The height it is at while it is aboard.
	var height: float = 0.0


class Station:
	var building: Node3D
	var ability: ElevatorAbility
	## Null while it doesn't work.
	var lift: Lift = null
	var state: State = State.IDLE
	## Where the platform is: 0 is the foot, 1 the top.
	var level: float = 0.0
	## Where it is going, the same way.
	var goal: float = 0.0
	var time: float = 0.0
	var waiting: Array[PlayerUnit] = []
	var riders: Array[PlayerUnit] = []


var _stations: Dictionary = {}   # building -> Station


func _ready() -> void:
	BuildGrid.building_registered.connect(_on_building_registered)
	BuildGrid.building_unregistered.connect(_on_building_unregistered)
	BuildGrid.buildings_changed.connect(_find_lifts)
	Terrain.opened.connect(func(_cells: Array[Vector2i]) -> void: _find_lifts())


func _exit_tree() -> void:
	# A unit and its ride refer to each other's lift, which would keep them after a restart.
	for station: Station in _stations.values():
		station.waiting.clear()
		station.riders.clear()
	NavManager.lifts.clear()


func _physics_process(delta: float) -> void:
	for station: Station in _stations.values():
		_drop_missing(station)
		if station.lift != null:
			_run(station, delta)
		_show(station)


static func _show(station: Station) -> void:
	var look := BuildingLook.of(station.building)
	if station.lift == null:
		look.show_platform(Vector3.ZERO, 0.0)
	else:
		var rise := station.lift.high - station.lift.low
		look.show_platform(
			station.lift.head - station.lift.platform + Vector3.UP * rise, rise * station.level)


# ---------------------------------------------------------------------------
# Public queries
# ---------------------------------------------------------------------------

## True if a building carries units now.
func is_working(building: Node3D) -> bool:
	return _stations.has(building) and _stations[building].lift != null


## How many units wait at an elevator or ride on it.
func users_of(building: Node3D) -> int:
	var station: Station = _stations.get(building)
	return 0 if station == null else station.waiting.size() + station.riders.size()


## A unit has come to one end and wants to get to the other.
func wait(unit: PlayerUnit, lift: Lift) -> void:
	if unit.ride != null:
		return
	var station: Station = _stations.get(lift.building)
	if station == null or station.lift != lift:
		unit.needs_path = true
		return
	unit.ride = Ride.new()
	unit.ride.lift = lift
	unit.ride.is_going_up = (
		unit.position.distance_squared_to(lift.foot) < unit.position.distance_squared_to(lift.head))
	station.waiting.append(unit)


## Where an elevator placed at a cell would go, or null if there is no cliff for it. It takes
## the nearest top. The building itself may stand there already.
static func lift_at(cell: Vector2i, footprint: Vector2i, ability: ElevatorAbility) -> Lift:
	var area := Rect2i(cell, footprint)
	var middle := BuildGrid.cell_to_world_center(cell, footprint)
	var best: Lift = null
	var best_out := ability.bridges + 1
	for side: Vector2i in SIDES:
		for out: int in range(1, best_out):
			var ends := _row_beside(area, side, out)
			if not ends.all(_is_cliff.bind(area, side, out)):
				break
			var landing := _row_beside(area, side, out + 1).filter(BuildGrid.is_free)
			if landing.is_empty():
				continue
			var head := _middle_of(landing)
			var foot: Variant = _foot_of(area, side)
			if foot == null:
				continue
			var low := Terrain.ground_height(foot)
			var high := Terrain.ground_height(head)
			if high - low < LEAST_RISE or high - low > ability.highest:
				continue
			best = Lift.new()
			best.ability = ability
			best.platform = middle
			best.head = head
			best.foot = foot
			best.low = low
			best.high = high
			best_out = out
			break
	return best


## The cells along one side of an area, so many cells away from it.
static func _row_beside(area: Rect2i, side: Vector2i, out: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if side.x != 0:
		var x := area.end.x - 1 + out if side.x > 0 else area.position.x - out
		for y: int in range(area.position.y, area.end.y):
			result.append(Vector2i(x, y))
	else:
		var y := area.end.y - 1 + out if side.y > 0 else area.position.y - out
		for x: int in range(area.position.x, area.end.x):
			result.append(Vector2i(x, y))
	return result


## True if everything from an area to one of the cells beside it is cliff.
static func _is_cliff(cell: Vector2i, _area: Rect2i, side: Vector2i, out: int) -> bool:
	for i: int in range(out):
		var at := cell - side * i
		if not BuildGrid.contains(at) or not Terrain.map.type_at(at).stops_shots:
			return false
	return true


## Where one gets on at the foot: across from the cliff if there is room, or else beside it.
static func _foot_of(area: Rect2i, cliff_side: Vector2i) -> Variant:
	var height := Terrain.plane_height(area)
	var sides: Array[Vector2i] = [-cliff_side]
	for side: Vector2i in SIDES:
		if side != cliff_side and side != -cliff_side:
			sides.append(side)
	for side: Vector2i in sides:
		var free := _row_beside(area, side, 1).filter(func(cell: Vector2i) -> bool:
			return BuildGrid.is_free(cell) and absf(
				Terrain.ground_height(BuildGrid.cell_to_world_center(cell, Vector2i.ONE)) - height
			) <= STEP)
		if not free.is_empty():
			return _middle_of(free)
	return null


## The middle of free cells beside each other, or of the first if they don't touch.
static func _middle_of(cells: Array) -> Vector3:
	var first := BuildGrid.cell_to_world_center(cells[0], Vector2i.ONE)
	var last := BuildGrid.cell_to_world_center(cells[-1], Vector2i.ONE)
	return (first + last) * 0.5 if first.distance_to(last) <= cells.size() - 0.9 else first


# ---------------------------------------------------------------------------
# Riding
# ---------------------------------------------------------------------------

func _height_of(station: Station) -> float:
	return lerpf(station.lift.low, station.lift.high, station.level)


func _run(station: Station, delta: float) -> void:
	station.time += delta
	match station.state:
		State.IDLE:
			var is_top := station.level > 0.5
			if _load(station, is_top):
				_begin(station, State.LOADING)
			elif not station.waiting.is_empty():
				station.goal = 0.0 if is_top else 1.0   # empty, to those at the other end
				_begin(station, State.RIDING)
		State.LOADING:
			var places := _places_on(station)
			if _walk_all(station, places, delta):
				station.goal = 0.0 if station.level > 0.5 else 1.0
				_begin(station, State.RIDING)
		State.RIDING:
			station.level = move_toward(
				station.level, station.goal, delta / station.lift.ride_time())
			for unit: PlayerUnit in station.riders:
				unit.ride.height = _height_of(station)
			if station.level == station.goal:
				_begin(station, State.IDLE if station.riders.is_empty() else State.UNLOADING)
		State.UNLOADING:
			var is_top := station.level > 0.5
			var places := PackedVector3Array()
			for unit: PlayerUnit in station.riders:
				places.append(station.lift.spot(is_top, unit.travel))
			if _walk_all(station, places, delta):
				for unit: PlayerUnit in station.riders:
					_let_go(unit)
				station.riders.clear()
				_begin(station, State.IDLE)


static func _begin(station: Station, state: State) -> void:
	station.state = state
	station.time = 0.0


## Take on those who wait at the end where the platform is, as many as fit. Something wide
## rides alone. Returns false if nobody waits there.
func _load(station: Station, is_top: bool) -> bool:
	var room := station.ability.room
	for unit: PlayerUnit in station.waiting.duplicate():
		if unit.ride.is_going_up == is_top:
			continue
		var takes := station.ability.room if unit.width() > 1 else unit.bodies().size()
		if takes > room and not station.riders.is_empty():
			break
		room -= takes
		station.waiting.erase(unit)
		station.riders.append(unit)
		unit.ride.is_aboard = true
		unit.ride.height = _height_of(station)
		unit.target = null
		if unit.squad != null:
			unit.squad.forget_targets()
	return not station.riders.is_empty()


## Where each of the riders stands on the platform.
static func _places_on(station: Station) -> PackedVector3Array:
	var result := PackedVector3Array()
	var count := station.riders.size()
	for i: int in range(count):
		var turn := i * 2.4
		var out := 0.0 if count == 1 else ROOM * sqrt((i + 0.5) / count)
		result.append(station.lift.platform + Vector3(cos(turn), 0.0, sin(turn)) * out)
	return result


## Have everybody walk to their places. Returns true once they are there.
func _walk_all(station: Station, places: PackedVector3Array, delta: float) -> bool:
	var are_there := true
	var is_late := station.time > PATIENCE
	for i: int in range(station.riders.size()):
		var unit := station.riders[i]
		var place := places[i]
		unit.mover.face(place - unit.position)
		unit.position = place if is_late else unit.position.move_toward(place, WALK_SPEED * delta)
		are_there = are_there and unit.position == place
		if unit.squad != null:
			are_there = unit.squad.crowd(place, ROOM, INF if is_late else WALK_SPEED * delta) and are_there
	return are_there


static func _let_go(unit: PlayerUnit) -> void:
	unit.ride = null
	unit.mover.lift = null
	unit.needs_path = true
	if unit.squad != null:
		unit.squad.regroup()


## Forget those who died or were sent elsewhere.
static func _drop_missing(station: Station) -> void:
	station.riders = station.riders.filter(func(unit: PlayerUnit) -> bool: return unit.is_alive())
	station.waiting = station.waiting.filter(func(unit: PlayerUnit) -> bool:
		return unit.is_alive() and unit.ride != null and unit.ride.lift == station.lift)


# ---------------------------------------------------------------------------
# Where they go
# ---------------------------------------------------------------------------

func _on_building_registered(building: Node3D, data: BuildingData, _cell: Vector2i) -> void:
	if ElevatorAbility.of(data) == null:
		return
	var station := Station.new()
	station.building = building
	station.ability = ElevatorAbility.of(data)
	_stations[building] = station


func _on_building_unregistered(building: Node3D, _data: BuildingData) -> void:
	var station: Station = _stations.get(building)
	if station != null:
		_stop(station)
		_stations.erase(building)


## Something was built or cleared. An elevator that got its way back works again.
func _find_lifts() -> void:
	NavManager.lifts.clear()
	for station: Station in _stations.values():
		var area := BuildGrid.footprint_of(station.building)
		var lift := lift_at(area.position, area.size, station.ability)
		if lift == null:
			_stop(station)
		elif station.lift == null or not station.lift.is_same(lift):
			_stop(station)
			lift.building = station.building
			station.lift = lift
		if station.lift != null:
			NavManager.lifts.append(station.lift)


## It no longer goes anywhere. Whoever is on it gets off at the nearer end.
static func _stop(station: Station) -> void:
	for unit: PlayerUnit in station.riders:
		if unit.is_alive():
			unit.put_at(NavManager.standable(
				station.lift.head if station.level > 0.5 else station.lift.foot, unit.travel))
			_let_go(unit)
	for unit: PlayerUnit in station.waiting:
		if unit.ride != null:
			_let_go(unit)
	station.riders.clear()
	station.waiting.clear()
	station.lift = null
	_begin(station, State.IDLE)


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

## Where the platforms are and who is on them. Those who wait walk up to it again.
func save(links: SaveLinks) -> Dictionary:
	var result: Dictionary = {}
	for station: Station in _stations.values():
		if station.lift != null:
			result[links.number_of(station.building)] = {
				"state": station.state, "level": station.level, "goal": station.goal,
				"time": station.time,
				"riders": station.riders.filter(func(unit: PlayerUnit) -> bool:
					return unit.is_alive()).map(func(unit: PlayerUnit) -> Array:
						return [links.number_of(unit), unit.ride.is_going_up, unit.ride.height]),
			}
	return result


## Call it once everything is built, because that says where the elevators go.
func restore(saved: Dictionary, links: SaveLinks) -> void:
	Terrain.refresh()
	_find_lifts()
	for number: int in saved:
		var row: Dictionary = saved[number]
		var station: Station = _stations.get(links.building(number))
		if station == null or station.lift == null:
			continue   # who was on it stands where the platform was
		station.state = row["state"]
		station.level = row["level"]
		station.goal = row["goal"]
		station.time = row["time"]
		for rider: Array in row["riders"]:
			var unit := links.unit(rider[0])
			unit.ride = Ride.new()
			unit.ride.lift = station.lift
			unit.ride.is_aboard = true
			unit.ride.is_going_up = rider[1]
			unit.ride.height = rider[2]
			unit.mover.lift = station.lift
			station.riders.append(unit)
	for station: Station in _stations.values():
		_show(station)
