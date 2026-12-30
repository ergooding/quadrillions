## WalkingBuildings — moves the buildings that have a MoveAbility.
## Created by main.gd and added as a scene child (NOT an autoload). Orders can be
## given while the game is paused; the building sets off when time goes on.
##
## A building on its way is off the grid: it blocks nothing, nothing can be built
## on top of it, and enemies fight it when they come within reach, like a unit. It
## only goes where its whole footprint fits, so walls hold it up too. On arrival
## it takes its cells and is an obstacle again.
##
## Selected together with units, it gets their orders from UnitOrders.
class_name WalkingBuildings
extends Node3D

## Emitted when a building has got another destination, or none any more.
signal destinations_changed

## Seconds between two looks for enemies that touch a walking building.
const THINK_INTERVAL: float = 0.25

## How quickly a walking building follows the height of the ground.
const FLOOR_SPEED: float = 8.0


## A building that can walk.
class Walker:
	var building: Node3D
	var data: BuildingData
	var mover: Mover
	var has_order: bool = false
	## The cell it was sent to, and the one it can get to that is closest.
	var wanted: Vector2i
	var destination: Vector2i
	## Stop on the way while something is in reach to shoot at.
	var fights: bool = false
	var is_fighting: bool = false
	## Those it was sent with, or null.
	var march: Formation.March = null
	## The orders for after this one: Dictionary with at, pace, fights and march.
	var later: Array = []
	## Shows the destination on the ground.
	var marker: Node3D = null


# Injected by main.gd before add_child.
var horde_manager: HordeManager = null
var tower_system: TowerSystem = null

var _walkers: Dictionary = {}   # building node -> Walker
var _travels: Dictionary = {}   # width -> Travel
var _think_left: float = 0.0
## Set when buildings came or went, so that ways must be worked out again.
var _outdated: bool = false


func _ready() -> void:
	BuildGrid.building_registered.connect(_on_building_registered)
	BuildGrid.building_unregistered.connect(_on_building_unregistered)
	BuildGrid.building_upgraded.connect(_on_building_upgraded)
	BuildGrid.buildings_changed.connect(func() -> void: _outdated = true)
	NavManager.navmesh_updated.connect(func() -> void: _outdated = true)


func _exit_tree() -> void:
	# A walker and its march refer to each other.
	for walker: Walker in _walkers.values():
		walker.march = null
		walker.later = []


## Send a building to a spot on the ground, or as close as it can get. Returns
## why that is not possible, or "". It walks no faster than pace. If it fights, it stops
## on the way for whatever it can shoot at. march is what it shares with those sent along.
func order(
		building: Node3D, at: Vector3, pace: float = INF, fights: bool = false,
		march: Formation.March = null) -> String:
	var walker: Walker = _walkers.get(building)
	if walker == null:
		return "That building can't walk."
	walker.mover.pace = pace
	walker.mover.held = 1.0
	_join(walker, march)
	walker.fights = fights
	walker.is_fighting = false
	var footprint := walker.data.footprint
	var last := Vector2i.ONE * BuildGrid.GRID_SIZE - footprint
	var asked := BuildGrid.footprint_at(at, footprint).position.clamp(Vector2i.ZERO, last)
	walker.wanted = asked
	if not BuildGrid.fits(asked, footprint, building):
		# The closest place on the same side of the walls.
		var none: Dictionary = {}
		var cells := StandPlanner.find_square(at, maxi(footprint.x, footprint.y), none)
		if not cells.is_empty():
			walker.wanted = cells[0]
	_find_way(walker)
	if walker.destination == _cell_of(walker) and not BuildGrid.is_walking(building):
		var stays := asked == walker.destination
		_finish(walker)
		return "" if stays else "The %s can't get any closer to that spot." % walker.data.display_name
	return ""


## Send several buildings to a spot, side by side with room for one cell between them.
## Returns why one of them can't get there, or "". With after, those on their way get there
## first. For pace and fights, see order.
func order_all(
		buildings: Array[Node3D], at: Vector3, pace: float = INF, fights: bool = false,
		after: bool = false, march: Formation.March = null) -> String:
	var columns := ceili(sqrt(buildings.size()))
	var rows := ceili(float(buildings.size()) / columns)
	var size := _largest(buildings)
	var problem := ""
	for i: int in range(buildings.size()):
		var column := i % columns - (columns - 1) * 0.5
		var row := i / columns - (rows - 1) * 0.5
		var offset := Vector3(column * (size.x + 1), 0.0, row * (size.y + 1))
		var walker: Walker = _walkers.get(buildings[i])
		if after and walker != null and walker.has_order:
			walker.later.append({
				"at": at + offset, "pace": pace, "fights": fights, "march": march})
			continue
		if walker != null:
			walker.later.clear()
		var refusal := order(buildings[i], at + offset, pace, fights, march)
		if refusal != "":
			problem = refusal
	return problem


## Have buildings stand where they are, and forget where they were going.
func stop(buildings: Array[Node3D]) -> void:
	for building: Node3D in buildings:
		var walker: Walker = _walkers.get(building)
		if walker != null and walker.has_order:
			walker.later.clear()
			order(building, building.position)


## How a building gets around. Those as wide as each other share one.
func travel_of(building: Node3D) -> Travel:
	var footprint: Vector2i = (building.get_meta("building_data") as BuildingData).footprint
	var width := maxi(footprint.x, footprint.y)
	if not _travels.has(width):
		var travel := Travel.new()
		travel.id = "walking_building_%d" % width
		travel.width = width
		travel.rides = false
		_travels[width] = travel
	return _travels[width]


## How fast the slowest of these buildings walks.
func speed_of(buildings: Array[Node3D]) -> float:
	var result := INF
	for building: Node3D in buildings:
		if _walkers.has(building):
			result = minf(result, _walkers[building].mover.speed)
	return result


## How much room buildings take up that order_all sends somewhere, from front to back.
func depth_of(buildings: Array[Node3D]) -> float:
	var size := _largest(buildings)
	return ceilf(sqrt(buildings.size())) * (maxi(size.x, size.y) + 1) - 1.0


static func _largest(buildings: Array[Node3D]) -> Vector2i:
	var size := Vector2i.ZERO
	for building: Node3D in buildings:
		var data: BuildingData = building.get_meta("building_data")
		size = Vector2i(maxi(size.x, data.footprint.x), maxi(size.y, data.footprint.y))
	return size


## The buildings on their way, or about to set off, where they are going to stand.
func planned() -> Array[PlannedBuilding]:
	var result: Array[PlannedBuilding] = []
	for walker: Walker in _walkers.values():
		if walker.has_order:
			result.append(PlannedBuilding.new(
				walker.data, walker.destination, PlannedBuilding.Status.OK
			))
	return result


## The same buildings themselves.
func ordered_buildings() -> Array[Node3D]:
	var result: Array[Node3D] = []
	for walker: Walker in _walkers.values():
		if walker.has_order:
			result.append(walker.building)
	return result


func _physics_process(delta: float) -> void:
	_think_left -= delta
	var thinks := _think_left <= 0.0
	if thinks:
		_think_left = THINK_INTERVAL
	var find_ways := _outdated
	_outdated = false
	for walker: Walker in _walkers.values():
		if not walker.has_order:
			continue
		if find_ways:
			_find_way(walker)
		if thinks:
			walker.is_fighting = walker.fights and tower_system.has_target(walker.building)
			if walker.march != null:
				walker.march.guide(walker.building, walker.mover)
		if not walker.is_fighting:
			_advance(walker, delta)
		if thinks and BuildGrid.is_walking(walker.building):
			horde_manager.engage_building(walker.building)


func _advance(walker: Walker, delta: float) -> void:
	var building := walker.building
	if not BuildGrid.is_walking(building):
		if walker.destination == _cell_of(walker):
			_finish(walker)
			_go_on(walker)
			return
		BuildGrid.lift_building(building)
		BuildingLook.of(building).walk(true)
	building.position = walker.mover.walk(building.position, delta)
	var look := building.get_node("Look") as Node3D
	look.position.y = lerpf(
		look.position.y, Terrain.height_at(building.position), 1.0 - exp(-FLOOR_SPEED * delta)
	)
	if walker.mover.is_walking() or _go_on(walker):
		return
	if BuildGrid.fits(walker.destination, walker.data.footprint, building):
		_finish(walker)
		look.position.y = Terrain.plane_height(
			Rect2i(walker.destination, walker.data.footprint)
		)
		# It stays the way it went.
		building.set_meta("facing", BuildingData.facing_towards(walker.mover.facing))
		BuildGrid.settle_building(building, walker.destination)
		BuildingLook.of(building).walk(false)
		BuildingLook.of(building).face(BuildGrid.facing_of(building))
	else:
		_outdated = true   # someone else took the spot


## Set off for the next of the orders that wait. Returns false if there is none.
func _go_on(walker: Walker) -> bool:
	if walker.later.is_empty():
		return false
	var next: Dictionary = walker.later.pop_front()
	order(walker.building, next["at"], next["pace"], next["fights"], next["march"])
	return true


## Have it keep together with others on the way.
func _join(walker: Walker, march: Formation.March) -> void:
	walker.march = march
	if march != null:
		march.walkers[walker.building] = walker
		march.rows[walker.building] = Formation.Row.HELPERS


func _finish(walker: Walker) -> void:
	walker.has_order = false
	walker.march = null
	walker.mover.follow(PackedVector3Array())
	if walker.marker != null:
		walker.marker.queue_free()
		walker.marker = null
	destinations_changed.emit()


# ---------------------------------------------------------------------------
# Finding the way
# ---------------------------------------------------------------------------

func _cell_of(walker: Walker) -> Vector2i:
	return BuildGrid.footprint_at(walker.building.position, walker.data.footprint).position


## Work out the way to the wanted cell. Every point of the grid stands for the
## whole footprint with its first cell there.
func _find_way(walker: Walker) -> void:
	var footprint := walker.data.footprint
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(Vector2i.ZERO, Vector2i.ONE * (BuildGrid.GRID_SIZE + 1) - footprint)
	# Buildings that touch at a corner are closed, for walking buildings as well.
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var size := BuildGrid.GRID_SIZE
	var closed: Array[Vector2i] = []
	var at_closed := BuildGrid.closed_ground.find(1)
	while at_closed >= 0:
		closed.append(Vector2i(at_closed % size, at_closed / size))
		at_closed = BuildGrid.closed_ground.find(1, at_closed + 1)
	for cell: Vector2i in BuildGrid.closed_cells():
		if BuildGrid.get_building(cell) != walker.building:
			closed.append(cell)
	for cell: Vector2i in closed:
		var covers_it := Rect2i(cell - footprint + Vector2i.ONE, footprint)
		grid.fill_solid_region(covers_it.intersection(grid.region))

	# Something may have been built where it is walking. Step out of that first.
	var start := _nearest_open(grid, _cell_of(walker))
	var cells := grid.get_id_path(start, _nearest_open(grid, walker.wanted), true)
	# It can cross what is lowered, but not stay on it.
	while cells.size() > 1 and not BuildGrid.fits(cells.back(), footprint, walker.building):
		cells.pop_back()
	var path := PackedVector3Array()
	for cell: Vector2i in cells:
		path.append(BuildGrid.cell_to_world_center(cell, footprint))
	# Don't step back to the first cell if it is already on its way to the next.
	var at := walker.building.position
	if path.size() > 1 and is_equal_approx(
		path[0].distance_to(at) + at.distance_to(path[1]), path[0].distance_to(path[1])
	):
		path.remove_at(0)
	if not cells.is_empty():
		path = _with_the_others(walker, path)
	walker.mover.follow(path)

	var destination: Vector2i = start if cells.is_empty() else cells.back()
	if walker.has_order and destination == walker.destination:
		return
	walker.has_order = true
	walker.destination = destination
	if walker.marker == null:
		walker.marker = Selection.make_outline(Vector2(footprint), Selection.OWN_COLOR)
		add_child(walker.marker)
	walker.marker.position = BuildGrid.cell_to_world_center(destination, footprint)
	destinations_changed.emit()


## The same way as the units it was sent with, so that they don't go around something on
## different sides. If that doesn't lead there, or it still stands, the way it has.
func _with_the_others(walker: Walker, path: PackedVector3Array) -> PackedVector3Array:
	if walker.march == null or not BuildGrid.is_walking(walker.building):
		return path
	var at := walker.building.position
	var own := travel_of(walker.building)
	var shared := walker.march.together if walker.march.together != null else own
	var spot := NavManager.standable(path[-1], shared)
	var result := NavManager.find_path(at, spot, shared)
	if result.is_empty() or result[-1].distance_to(spot) > 0.5:
		return path
	if result[-1].distance_to(path[-1]) > 0.01:
		result.append_array(NavManager.find_path(result[-1], path[-1], own))
	return result if result[-1].distance_to(path[-1]) < 0.01 else path


func _nearest_open(grid: AStarGrid2D, cell: Vector2i) -> Vector2i:
	if not grid.is_point_solid(cell):
		return cell
	for reach: int in range(1, BuildGrid.GRID_SIZE):
		var best := cell
		var best_distance := INF
		var ring := Rect2i(cell, Vector2i.ONE).grow(reach).intersection(grid.region)
		for x: int in range(ring.position.x, ring.end.x):
			for y: int in range(ring.position.y, ring.end.y):
				var at := Vector2i(x, y)
				var distance := (at - cell).length_squared()
				if distance < best_distance and not grid.is_point_solid(at):
					best = at
					best_distance = distance
		if best_distance < INF:
			return best
	return cell


func _on_building_registered(building: Node3D, data: BuildingData, _cell: Vector2i) -> void:
	var move := MoveAbility.of(data)
	if move == null:
		return
	var walker := Walker.new()
	walker.building = building
	walker.data = data
	walker.mover = Mover.new(move)
	_walkers[building] = walker


func _on_building_unregistered(building: Node3D, _data: BuildingData) -> void:
	if _walkers.has(building):
		_finish(_walkers[building])
		_walkers[building].later = []
		_walkers.erase(building)


## It goes on to where it was going, at its new pace. All levels have the same footprint.
func _on_building_upgraded(building: Node3D, _old_data: BuildingData, data: BuildingData) -> void:
	var walker: Walker = _walkers.get(building)
	if walker == null:
		return
	walker.data = data
	walker.mover.change(MoveAbility.of(data))


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

## Where they are going. A building that is on its way has been lifted by BuildGrid already.
func save(links: SaveLinks) -> Dictionary:
	var result: Dictionary = {}
	for walker: Walker in _walkers.values():
		result[links.number_of(walker.building)] = {
			"has_order": walker.has_order, "wanted": walker.wanted,
			"mover": SaveLinks.pick(walker.mover, [&"speed", &"facing", &"pace"]),
			"fights": walker.fights, "march": links.place_of_shared(walker.march),
			"later": walker.later.map(func(next: Dictionary) -> Dictionary:
				return next.merged({"march": links.place_of_shared(next["march"])}, true)),
		}
	return result


func restore(saved: Dictionary, links: SaveLinks) -> void:
	for number: int in saved:
		var building := links.building(number)
		var walker: Walker = _walkers.get(building)
		if walker == null:
			continue
		SaveLinks.put(walker.mover, [&"speed", &"facing", &"pace"], saved[number]["mover"])
		walker.fights = saved[number].get("fights", false)
		walker.later = saved[number].get("later", []).map(func(next: Dictionary) -> Dictionary:
			return next.merged({"march": links.shared_at(next["march"])}, true))
		_join(walker, links.shared_at(saved[number].get("march", SaveLinks.NONE)) as Formation.March)
		if BuildGrid.is_walking(building):
			BuildingLook.of(building).walk(true)
			(building.get_node("Look") as Node3D).position.y = Terrain.height_at(building.position)
		if saved[number]["has_order"]:
			walker.wanted = saved[number]["wanted"]
			_find_way(walker)
