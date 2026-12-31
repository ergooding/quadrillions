## BuildingLooks — tells the looks of buildings what goes on: walls join up with their
## neighbors, guns turn to what they shoot at, improvements show, and machines run while there is
## something to do. Created by main.gd and
## added as a scene child (NOT an autoload). Looks only.
class_name BuildingLooks
extends Node

## The cells around one, in the order of the bits of BuildingLook.join_up.
const SIDES: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1), Vector2i(-1, -1),
	Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1),
]

## Seconds between two looks at what buildings are busy with.
const LOOK_INTERVAL: float = 0.25

# Injected by main.gd before add_child.
var tower_system: TowerSystem = null
var building_types: Array[BuildingData] = []

var _walls: Dictionary = {}   # BuildingData -> the type that can carry it, like a wall a tower

## Set when buildings came or went, so that walls must look at their neighbors again.
var _outdated: bool = true
var _training: Training = null
var _research: Research = null
var _orbit: Orbit = null
var _look_left: float = 0.0
var _busy: Dictionary = {}   # building -> what it is doing, the name of a movement of its look
var _runs: Array[Node3D] = []   # the finished buildings that work all the time


func _ready() -> void:
	for data: BuildingData in building_types:
		for carried: BuildingData in data.can_carry:
			_walls[carried] = data
	BuildGrid.buildings_changed.connect(func() -> void: _outdated = true)
	BuildGrid.site_added.connect(
		func(_building: Node3D, _data: BuildingData, _cell: Vector2i) -> void: _outdated = true)
	BuildGrid.site_removed.connect(func(_building: Node3D) -> void: _outdated = true)
	BuildGrid.site_changed.connect(
		func(_building: Node3D, _data: BuildingData) -> void: _outdated = true)
	BuildGrid.building_upgraded.connect(
		func(_building: Node3D, _old: BuildingData, _data: BuildingData) -> void: _outdated = true)
	BuildGrid.building_improved.connect(func(building: Node3D) -> void:
		BuildingLook.of(building).show_levels(Improvements.levels_of(building)))
	BuildGrid.health_changed.connect(func(building: Node3D) -> void:
		BuildingLook.of(building).show_harm(
			1.0 - BuildGrid.get_health(building) / BuildGrid.full_health_of(building)))
	Progress.assets_changed.connect(func() -> void:
		for building: Node3D in BuildGrid.buildings_by_age():
			BuildingLook.of(building).show_spikes()
		_outdated = true)
	tower_system.fired.connect(func(building: Node3D, at: Vector3) -> void:
		BuildingLook.of(building).shoot_at(at, tower_system.haste_of(building)))
	tower_system.reloading.connect(func(building: Node3D, seconds: float) -> void:
		BuildingLook.of(building).reload(seconds))


## Show what the player's buildings do. main.gd calls it once those who know exist.
func follow(training: Training, gathering: Gathering, research: Research, orbit: Orbit,
		upgrades: Upgrades) -> void:
	_training = training
	_research = research
	_orbit = orbit
	training.unit_came_out.connect(func(building: Node3D, _unit: PlayerUnit) -> void:
		BuildingLook.of(building).show_once("done"))
	gathering.delivered.connect(func(node: Node3D) -> void:
		BuildingLook.of(node).show_batch())
	orbit.launched.connect(func(building: Node3D) -> void:
		BuildingLook.of(building).show_once("launch"))
	orbit.delivered.connect(func(building: Node3D, _shipment: ShipmentData) -> void:
		BuildingLook.of(building).show_once("land"))
	upgrades.upgraded.connect(func(building: Node3D, _data: BuildingData) -> void:
		BuildingLook.of(building).show_once("grip"))


func _show_work() -> void:
	var busy: Dictionary = {}
	for building: Variant in _runs:
		if is_instance_valid(building):
			busy[building] = "run"
	for building: Node3D in _orbit.busy_buildings():
		busy[building] = "away"
	for building: Node3D in _research.busy_buildings():
		busy[building] = "research"
	for building: Node3D in _training.busy_buildings():
		busy[building] = "train"
	for building: Variant in _busy:
		if is_instance_valid(building) and not busy.has(building):
			BuildingLook.of(building).show_work("")
	for building: Node3D in busy:
		BuildingLook.of(building).show_work(busy[building])
	_busy = busy


func _process(delta: float) -> void:
	_look_left -= delta
	if _look_left <= 0.0 and _training != null:
		_look_left = LOOK_INTERVAL
		_show_work()
	if not _outdated:
		return
	_outdated = false
	var taken: Dictionary = {}   # cell -> building
	for cell: Vector2i in BuildGrid.occupied_cells():
		taken[cell] = BuildGrid.get_building(cell)
	_runs.clear()
	for building: Node3D in taken.values():
		if BuildingLook.of(building).has_motion("run") and not _runs.has(building):
			_runs.append(building)
	var sites := BuildGrid.sites()
	for building: Node3D in sites:
		var area: Rect2i = BuildGrid.footprint_of(building)
		for x: int in range(area.position.x, area.end.x):
			for y: int in range(area.position.y, area.end.y):
				taken[Vector2i(x, y)] = building
	# What is lowered fills no corner. Beside it, a wall reaches out to the edge of its own cell.
	var closed := taken
	if not BuildGrid.lowered_buildings().is_empty():
		closed = {}
		for cell: Vector2i in taken:
			if not BuildGrid.is_lowered(taken[cell]):
				closed[cell] = taken[cell]
	for cell: Vector2i in taken:
		var building: Node3D = taken[cell]
		var look := BuildingLook.of(building)
		var wall: BuildingData = _walls.get(look.data)
		if not look.joins_up() and wall == null:
			continue
		var sides := 0
		for i: int in range(SIDES.size()):
			var side := SIDES[i]
			# A corner only counts if there is no way around it through a cell beside both.
			var is_corner := side.x != 0 and side.y != 0
			var is_linked := is_corner and (
				closed.has(cell + Vector2i(side.x, 0)) or closed.has(cell + Vector2i(0, side.y))
			)
			if (closed if is_corner else taken).has(cell + side) and not is_linked:
				if _reaches_out(look, BuildingLook.of(taken[cell + side])):
					sides |= 1 << i
		if wall == null:
			look.join_up(sides)
		else:
			look.join_wall(wall, sides)


## True if a building has an arm towards a neighbor. A wall does for all of them, and a tower only
## for the wall and the other towers in it.
func _reaches_out(look: BuildingLook, other: BuildingLook) -> bool:
	if look.joins_up():
		return true
	var wall: BuildingData = _walls.get(look.data)
	return wall != null and (other.data == wall or _walls.get(other.data) == wall)


## True if two neighbors close the gap between them by themselves, each with an arm.
func are_joined(building: Node3D, other: Node3D) -> bool:
	var look := BuildingLook.of(building)
	var other_look := BuildingLook.of(other)
	return _reaches_out(look, other_look) and _reaches_out(other_look, look)
