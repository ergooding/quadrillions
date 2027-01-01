## Lowering — lowers buildings with a LowerAbility into the ground and raises them again, when the
## player says so. Created by main.gd and added as a scene child (NOT an autoload). BuildGrid keeps
## which ones are down; this knows which are on their way.
##
## Orders work while paused. Any number of buildings go down or up as one step, so that all ways
## are only worked out once.
class_name Lowering
extends Node

## What the player ordered has changed, so what is planned looks different.
signal orders_changed
## Some have begun to go down or to come up.
signal moved(buildings: Array[Node3D], goes_down: bool)

## Seconds between two looks at whether somebody is still on those that are to come up.
const LOOK_INTERVAL: float = 0.2
## What is raised within so many seconds counts as raised together.
const TOGETHER: float = 1.0
## How far from the edge of a building a local still is in its way, in world units.
const MARGIN: float = 0.3
## Whoever is this close to the edge of one that comes up is thrown back, if it does that.
const BESIDE: float = 1.0

# Injected by main.gd before add_child.
var horde_manager: HordeManager = null
var unit_manager: UnitManager = null
var upgrades: Upgrades = null

var _sinking: Dictionary = {}   # going down -> seconds left
var _waiting: Dictionary = {}   # down, and to come up as soon as nobody is on it -> true
var _rising: Dictionary = {}    # coming up, closed already -> seconds left. Looks only.

## Seconds until others can be raised, how often some were during this wave, and how long ago.
var _rest_left: float = 0.0
var _times_raised: int = 0
var _since_raised: float = INF
## Rest and times as they were before the last order to raise, to take that back.
var _before: Array = [0.0, 0]
var _look_left: float = 0.0


func _ready() -> void:
	BuildGrid.building_unregistered.connect(func(building: Node3D, _data: BuildingData) -> void:
		var was_ordered := _sinking.erase(building)
		was_ordered = _waiting.erase(building) or was_ordered
		_rising.erase(building)
		if was_ordered:
			orders_changed.emit())
	horde_manager.wave_started.connect(func(_index: int, _size: int) -> void: _times_raised = 0)


func _physics_process(delta: float) -> void:
	_since_raised += delta
	_rest_left = maxf(_rest_left - delta, 0.0)
	_sink(delta)
	_rise(delta)
	_look_left -= delta
	if _look_left > 0.0:
		return
	_look_left = LOOK_INTERVAL
	if (_times_raised > 0 or _rest_left > 0.0) and horde_manager.raider_count() == 0:
		_rest_left = 0.0
		_times_raised = 0
	if not _waiting.is_empty():
		_raise_clear_ones()


# ---------------------------------------------------------------------------
# What the player asks for
# ---------------------------------------------------------------------------

## Those of some buildings that can be lowered now.
func lowerable(buildings: Array[Node3D]) -> Array[Node3D]:
	return buildings.filter(_is_lowerable)


## Those of some buildings that are down or going there.
func raisable(buildings: Array[Node3D]) -> Array[Node3D]:
	return buildings.filter(_is_raisable)


## Those of some buildings that can be lowered now, with all that are joined to them by others that
## can be, corners included.
func lowerable_joined(buildings: Array[Node3D]) -> Array[Node3D]:
	return _with_joined(buildings, _is_lowerable)


## The same for those that are down or going there.
func raisable_joined(buildings: Array[Node3D]) -> Array[Node3D]:
	return _with_joined(buildings, _is_raisable)


func _with_joined(buildings: Array[Node3D], belongs: Callable) -> Array[Node3D]:
	var result: Array[Node3D] = buildings.filter(belongs)
	var seen: Dictionary = {}
	for building: Node3D in result:
		seen[building] = true
	var next := 0
	while next < result.size():
		var around := BuildGrid.footprint_of(result[next]).grow(1)
		next += 1
		for x: int in range(around.position.x, around.end.x):
			for y: int in range(around.position.y, around.end.y):
				var other := BuildGrid.get_building(Vector2i(x, y))
				if other != null and not seen.has(other):
					seen[other] = true
					if belongs.call(other):
						result.append(other)
	return result


func _is_lowerable(building: Node3D) -> bool:
	return (
		_can_move(building) and not _sinking.has(building)
		and (not BuildGrid.is_lowered(building) or _waiting.has(building)))


func _is_raisable(building: Node3D) -> bool:
	return (
		_sinking.has(building)
		or (BuildGrid.is_lowered(building) and not _waiting.has(building)))


func _can_move(building: Node3D) -> bool:
	return (
		LowerAbility.of(building.get_meta("building_data")) != null
		and not BuildGrid.is_site(building) and not upgrades.is_upgrading(building))


## Seconds until any can be raised again. Nothing but a wave on its way makes it more than 0.
func rest_left() -> float:
	return 0.0 if _since_raised <= TOGETHER else _rest_left


## Lower those of some buildings that are up, or call off that they come up. Returns how many.
func lower(buildings: Array[Node3D]) -> int:
	var chosen := lowerable(buildings)
	var had_waiting := not _waiting.is_empty()
	for building: Node3D in chosen:
		if not _waiting.erase(building):
			_sinking[building] = LowerAbility.of(building.get_meta("building_data")).lower_time
	# Planned while paused, and planned differently: that costs nothing.
	if had_waiting and _waiting.is_empty() and _since_raised == 0.0:
		_rest_left = _before[0]
		_times_raised = _before[1]
		_since_raised = INF
	if not chosen.is_empty():
		orders_changed.emit()
		moved.emit(chosen.filter(func(building: Node3D) -> bool: return _sinking.has(building)), true)
	return chosen.size()


## Raise those of some buildings that are down, or stop them on their way there. Returns how many,
## which is 0 as long as rest_left has to be waited for.
func raise(buildings: Array[Node3D]) -> int:
	var chosen := raisable(buildings)
	if rest_left() > 0.0:
		chosen = chosen.filter(is_sinking)
	var down := chosen.filter(func(building: Node3D) -> bool: return not is_sinking(building))
	for building: Node3D in chosen:
		if _sinking.erase(building):
			_show(building, 0.0)   # it still closes the way
		else:
			_waiting[building] = true
	if not down.is_empty() and _since_raised > TOGETHER:
		_before = [_rest_left, _times_raised]
		if horde_manager.raider_count() > 0:
			_since_raised = 0.0
			_rest_left = _ability_of(down[0]).rest_after(_times_raised)
			_times_raised += 1
	if not chosen.is_empty():
		orders_changed.emit()
	return chosen.size()


## True for one that comes up as soon as nobody is on it.
func is_waiting(building: Node3D) -> bool:
	return _waiting.has(building)


func is_sinking(building: Node3D) -> bool:
	return _sinking.has(building)


## Those that will be down once all orders are carried out, as building -> true. For the preview.
func planned_lowered() -> Dictionary:
	var result := BuildGrid.lowered_buildings().duplicate()
	for building: Node3D in _waiting:
		result.erase(building)
	for building: Node3D in _sinking:
		result[building] = true
	return result


# ---------------------------------------------------------------------------
# Going down and coming up
# ---------------------------------------------------------------------------

func _sink(delta: float) -> void:
	var done: Array[Node3D] = []
	for building: Node3D in _sinking:
		_sinking[building] -= delta
		_show(building, 1.0 - maxf(_sinking[building], 0.0) / _ability_of(building).lower_time)
		if _sinking[building] <= 0.0:
			done.append(building)
	for building: Node3D in done:
		_sinking.erase(building)
	if not done.is_empty():
		BuildGrid.set_lowered(done, true)


func _rise(delta: float) -> void:
	for building: Node3D in _rising.keys():
		_rising[building] -= delta
		_show(building, maxf(_rising[building], 0.0) / _ability_of(building).raise_time)
		if _rising[building] <= 0.0:
			_rising.erase(building)


func _raise_clear_ones() -> void:
	var walked_on := _cells_walked_on()
	var clear: Array[Node3D] = []
	for building: Node3D in _waiting:
		if _is_clear(building, walked_on):
			clear.append(building)
	if clear.is_empty():
		return
	for building: Node3D in clear:
		_waiting.erase(building)
		_rising[building] = _ability_of(building).raise_time
	BuildGrid.set_lowered(clear, false)
	moved.emit(clear, false)
	_throw_back_from(clear)


## Everybody goes once, away from what is closest to them.
func _throw_back_from(raised: Array[Node3D]) -> void:
	var nearest: Dictionary = {}   # HordeUnit -> [distance, building]
	for building: Node3D in raised:
		if _ability_of(building).throws_back <= 0.0:
			continue
		var cells := BuildGrid.size_of(building)
		var reach := maxi(cells.x, cells.y) * 0.75 + BESIDE
		for native: HordeUnit in horde_manager.index.around(building.position, reach):
			var distance := BuildGrid.distance_to_building(building, native.position)
			if distance <= BESIDE and (
				not nearest.has(native) or distance < nearest[native][0]
			):
				nearest[native] = [distance, building]
	for native: HordeUnit in nearest:
		var building: Node3D = nearest[native][1]
		horde_manager.throw_back(
			native, BuildGrid.closest_spot(building, native.drawn_position()),
			_ability_of(building).throws_back)


## The cells that the player's units are crossing. Those who stand around don't count: they step
## aside, as they do for anything that is built where they are.
func _cells_walked_on() -> Dictionary:
	var result: Dictionary = {}
	for unit: PlayerUnit in unit_manager.units:
		if unit.is_alive() and (unit.is_under_way or unit.flight != null):
			for spot: Vector3 in unit.bodies():
				result[BuildGrid.world_to_cell(spot)] = true
	return result


func _is_clear(building: Node3D, walked_on: Dictionary) -> bool:
	var cells := BuildGrid.footprint_of(building)
	for x: int in range(cells.position.x, cells.end.x):
		for y: int in range(cells.position.y, cells.end.y):
			if walked_on.has(Vector2i(x, y)):
				return false
	if BuildGrid.is_walked_on(Rect2(cells)):
		return false
	var reach := maxi(cells.size.x, cells.size.y) * 0.75 + MARGIN
	for native: HordeUnit in horde_manager.index.around(building.position, reach):
		if BuildGrid.distance_to_building(building, native.position) < MARGIN:
			return false
	return true


func _ability_of(building: Node3D) -> LowerAbility:
	return LowerAbility.of(building.get_meta("building_data"))


func _show(building: Node3D, share: float) -> void:
	BuildingLook.of(building).show_lowered(share)


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

func save(links: SaveLinks) -> Dictionary:
	return {
		"sinking": links.numbered(_sinking), "waiting": links.numbered(_waiting),
		"rest_left": _rest_left, "times_raised": _times_raised, "since_raised": _since_raised,
	}


## Which ones are down comes with the buildings.
func restore(saved: Dictionary, links: SaveLinks) -> void:
	_sinking = links.with_things(saved.get("sinking", {}))
	_waiting = links.with_things(saved.get("waiting", {}))
	_rest_left = saved.get("rest_left", 0.0)
	_times_raised = saved.get("times_raised", 0)
	_since_raised = saved.get("since_raised", INF)
	for building: Node3D in _sinking:
		_show(building, 1.0 - _sinking[building] / _ability_of(building).lower_time)
