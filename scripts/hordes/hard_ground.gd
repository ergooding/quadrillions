## HardGround — what the ground around the player's buildings does to natives who walk there: it
## wears them out, a narrow gap makes them easy to hit, spikes on walls scratch them, and they stop
## to look at the wares of a market. Only doctrines of the faction bring any of that; see Creed,
## ThornsAbility.near and StallAbility. HordeManager owns it.
##
## Everybody gets a look a few times per second, some with each step, so that a large wave stays
## cheap.
class_name HardGround
extends RefCounted

const FRAMES_PER_LOOK: int = 15

const SIDE: int = BuildGrid.GRID_SIZE

## How often a second one who stands beside spikes with an element shows it, how many can in a tick, and
## seconds until one in the same cell can again.
const BREATHS: float = 1.5
const MOST_BREATHS: int = 30
const BREATH_AGAIN: float = 1.5

var _horde: HordeManager = null
var _is_outdated: bool = true
## True if anything at all has to be looked at.
var _is_needed: bool = false
var _has_narrow: bool = false
## For each cell: 1 in a gap one cell wide, and the damage per second from walls beside it.
var _narrow := PackedByteArray()
var _spikes := PackedFloat32Array()
## The spikes that are imbued with something: for each cell the number of one of the kinds, counted
## from 1, and what each does, as Swarm.touch wants it.
var _beside := PackedByteArray()
var _kinds: Array[ThornsAbility] = []
var _touches: Array[PackedFloat32Array] = []
var _stalls: Dictionary = {}   # building node -> StallAbility
var _has_spikes: bool = false


func _init(horde: HordeManager) -> void:
	_horde = horde
	var forget := func() -> void: _is_outdated = true
	BuildGrid.buildings_changed.connect(forget)
	BuildGrid.building_upgraded.connect(
		func(_building: Node3D, _old: BuildingData, _data: BuildingData) -> void: forget.call())
	BuildGrid.buildings_lowered.connect(
		func(_buildings: Array[Node3D], _are_down: bool) -> void: forget.call())
	Terrain.opened.connect(func(_cells: Array[Vector2i]) -> void: forget.call())
	Progress.changed.connect(forget)


## How many times the damage of a hit somebody takes for where they are and how far they came.
func force_on(unit: HordeUnit) -> float:
	var creed := Progress.creed
	var result := 1.0
	if unit.trodden > 0.0:
		result += minf(unit.trodden * creed.trodden_damage, creed.trodden_most)
	if creed.narrow_damage > 0.0 and is_narrow(BuildGrid.world_to_cell(unit.position)):
		result *= 1.0 + creed.narrow_damage
	return result


## True for a free cell with something closed on both sides of it, at least one of them a building.
func is_narrow(cell: Vector2i) -> bool:
	if _is_outdated:
		_look_around()
	return _has_narrow and BuildGrid.contains(cell) and _narrow[cell.y * SIDE + cell.x] == 1


## Once per physics frame.
func update(frame: int, delta: float) -> void:
	if _is_outdated:
		_look_around()
	if not _is_needed:
		return
	if not _kinds.is_empty():
		_touch(frame, delta)
	if not (_has_spikes or not _stalls.is_empty() or Progress.creed.trodden_damage > 0.0):
		return
	var treads := Progress.creed.trodden_damage > 0.0 and _horde.build_area != null
	var ground := _horde.build_area.cells() if treads else PackedByteArray()
	var units := _horde.units
	for i: int in range(frame % FRAMES_PER_LOOK, units.size(), FRAMES_PER_LOOK):
		var unit := units[i]
		if unit.state != HordeUnit.State.MOVING or unit.flight != null:
			continue
		var cell := BuildGrid.world_to_cell(unit.position)
		if not BuildGrid.contains(cell):
			continue
		var at := cell.y * SIDE + cell.x
		if treads:
			if ground[at] != 0:
				unit.trodden += unit.walked - unit.trod_at
			unit.trod_at = unit.walked
		if not _stalls.is_empty() and unit.territory == null:
			_show_wares(unit)
		if _has_spikes and _spikes[at] > 0.0:
			_horde.damage_unit(
				unit, _spikes[at] * delta * FRAMES_PER_LOOK, -unit.facing, null, null, 0.0,
				ThornsAbility.TYPES)


## Whoever stands or walks beside spikes feels what is on them.
func _touch(frame: int, delta: float) -> void:
	var stunned: Array = _horde.swarm.touch(
		frame, FRAMES_PER_LOOK, delta * FRAMES_PER_LOOK, _beside, _touches)
	for i: int in range(0, stunned.size(), 2):
		for element: Element in _kinds[stunned[i + 1]].elements:
			# One before it may have jumped on to this one.
			if element.of_near().stuns > 0.0 and stunned[i].can_be_shaken():
				_horde.shock(stunned[i], element)
	_show_touched(frame)


## Flakes and wisps around those who stand beside spikes with an element. Each has BREATHS a second,
## but not more than a few start in a tick.
func _show_touched(frame: int) -> void:
	var units := _horde.units
	if units.is_empty() or _horde.shots == null:
		return
	var tries := clampi(ceili(units.size() * BREATHS / Engine.physics_ticks_per_second), 1, MOST_BREATHS)
	if units.size() * BREATHS < Engine.physics_ticks_per_second and frame % 2 == 0:
		return
	for i: int in range(tries):
		var unit: HordeUnit = units.pick_random()
		var cell := BuildGrid.world_to_cell(unit.position)
		if not unit.is_seen or unit.flight != null or not BuildGrid.contains(cell):
			continue
		var kind := _beside[cell.y * SIDE + cell.x]
		if kind > 0 and _horde.shots.may_leave(unit.position, BREATH_AGAIN):
			for element: Element in _kinds[kind - 1].elements:
				_horde.shots.breathe(unit.drawn_position(), element)


func _show_wares(unit: HordeUnit) -> void:
	for building: Node3D in _stalls:
		var stall: StallAbility = _stalls[building]
		if unit.stalls_seen.size() >= stall.most or (
			BuildGrid.distance_to_building(building, unit.position) > stall.radius
			or building.get_instance_id() in unit.stalls_seen
		):
			continue
		unit.stalls_seen.append(building.get_instance_id())
		unit.stunned_for = maxf(unit.stunned_for, stall.seconds)
		unit.is_affected = true
		return


func _look_around() -> void:
	_is_outdated = false
	_stalls.clear()
	_has_spikes = false
	_kinds.clear()
	_touches.clear()
	_has_narrow = Progress.creed.narrow_damage > 0.0
	for building: Node3D in BuildGrid.buildings_by_age():
		if BuildGrid.is_site(building) or BuildGrid.is_walking(building):
			continue
		var data: BuildingData = building.get_meta("building_data")
		var stall := StallAbility.of(data)
		if stall != null:
			_stalls[building] = stall
		var thorns := ThornsAbility.of(data)
		if thorns == null or BuildGrid.is_lowered(building):
			continue
		if not thorns.elements.is_empty():
			_imbue_beside(building, thorns)
		if thorns.near > 0.0:
			if not _has_spikes:
				_has_spikes = true
				_spikes.resize(SIDE * SIDE)
				_spikes.fill(0.0)
			_mark_beside(building, thorns.near)
	if _has_narrow:
		_find_gaps()
	_is_needed = _has_spikes or not _kinds.is_empty() or not _stalls.is_empty() or Progress.creed.trodden_damage > 0.0


func _mark_beside(building: Node3D, damage: float) -> void:
	for at: int in _places_beside(building):
		_spikes[at] = maxf(_spikes[at], damage)


func _imbue_beside(building: Node3D, thorns: ThornsAbility) -> void:
	if _kinds.is_empty():
		_beside.resize(SIDE * SIDE)
		_beside.fill(0)
	if thorns not in _kinds:
		_kinds.append(thorns)
		_touches.append(_touch_of(thorns))
	var number := _kinds.find(thorns) + 1
	for at: int in _places_beside(building):
		_beside[at] = number


## All that its elements do to whoever is beside it.
static func _touch_of(thorns: ThornsAbility) -> PackedFloat32Array:
	var result := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	for element: Element in thorns.elements:
		var effect := element.of_near()
		if effect == null:
			continue
		if effect.slows > result[0]:
			result[0] = effect.slows
			result[1] = effect.slows * effect.slows_heavy
			result[2] = effect.slow_time
		if effect.stings > result[3]:
			result[3] = effect.stings
			result[4] = effect.sting_time
		if effect.stuns > 0.0:
			result[5] = maxf(result[5], effect.stun_chance)
	return result


## The cells that share a side with a building, by their number.
static func _places_beside(building: Node3D) -> PackedInt32Array:
	var result := PackedInt32Array()
	var area := BuildGrid.footprint_of(building)
	for cell: Vector2i in Masonry.cells_around(area):
		var is_corner := (
			(cell.x < area.position.x or cell.x >= area.end.x)
			and (cell.y < area.position.y or cell.y >= area.end.y))
		if not is_corner and BuildGrid.contains(cell):
			result.append(cell.y * SIDE + cell.x)
	return result


func _find_gaps() -> void:
	_narrow.resize(SIDE * SIDE)
	_narrow.fill(0)
	var beside: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	for built: Vector2i in BuildGrid.occupied_cells():
		if not _is_built(built):
			continue
		for way: Vector2i in beside:
			var cell := built + way
			if BuildGrid.contains(cell) and not _is_closed(cell) and _is_closed(cell + way):
				_narrow[cell.y * SIDE + cell.x] = 1


func _is_built(cell: Vector2i) -> bool:
	var building := BuildGrid.get_building(cell)
	return building != null and not BuildGrid.is_lowered(building)


func _is_closed(cell: Vector2i) -> bool:
	return not BuildGrid.contains(cell) or _is_built(cell) or Terrain.map.is_closed(cell)
