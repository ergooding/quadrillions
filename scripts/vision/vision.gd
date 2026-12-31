## Vision — knows what the player sees and has seen: every cell is unexplored, explored or in
## sight. Ask it, and nobody else, whether natives show somewhere. It also finds the settlements
## of the natives. Created by main.gd and added as a scene child (NOT an autoload).
##
## Whatever has a SightAbility sees a plain circle around it. FogLook draws the result on the map,
## and the minimap draws the same texture.
class_name Vision
extends Node

## Emitted when a settlement comes into sight for the first time.
signal settlement_found(settlement: Settlement)

const SIZE: int = BuildGrid.GRID_SIZE
## Seconds between two looks at everything.
const INTERVAL: float = 0.15
## How dark a cell is in the texture, as its alpha. Nothing shows through the first.
const UNEXPLORED := Color(0.0, 0.0, 0.0, 1.0)
const EXPLORED := Color(0.0, 0.0, 0.0, 0.52)
const IN_SIGHT := Color(0.0, 0.0, 0.0, 0.0)
## How far beyond the area where it lets the player build a building sees, in cells.
const BEYOND_TERRITORY: float = 2.0

# Set by main.gd before add_child.
var map: MapData = null
var unit_manager: UnitManager = null
## What counts as explored from the start, such as what showed before the landing.
var known_before: Array[Rect2i] = []

## What save returned, for a game that is loaded. Set by main.gd before add_child as well.
var saved: Dictionary = {}

## False if the player sees everything, as in the Waves mode.
var enabled: bool = true:
	set(value):
		enabled = value
		_left = 0.0
		if is_inside_tree():
			for settlement: Settlement in map.settlements:
				settlement.is_revealed = not enabled or _found.has(settlement)
			_look()

## One pixel per cell, black and as dark as the constants above say.
var texture: ImageTexture = null

## The settlements that came into sight.
var _found: Dictionary = {}   # Settlement -> true
## What the player has seen, and that with what is in sight now on top.
var _explored: Image = null
var _now: Image = null
## The bytes of the latter: two per cell, of which the second is how dark it is.
var _cells: PackedByteArray = PackedByteArray()
## What the buildings that stand see, as few rectangles as possible. Worked out again after they
## have changed.
var _still: Array[Rect2i] = []
var _outdated: bool = true
var _left: float = 0.0
## Radius -> the rows of a circle around cell 0, 0.
static var _circles: Dictionary = {}


func _ready() -> void:
	_explored = picture_of(known_before, EXPLORED)
	if not saved.is_empty():
		_explored = Image.create_from_data(
			SIZE, SIZE, false, Image.FORMAT_LA8, _as_dark_as_now(saved["explored"]))
		for i: int in saved["found"]:
			_found[map.settlements[i]] = true
		saved = {}
	_now = _explored.duplicate()
	_cells = _now.get_data()
	texture = ImageTexture.create_from_image(_now)
	BuildGrid.buildings_changed.connect(_forget_buildings)
	BuildGrid.building_improved.connect(func(_building: Node3D) -> void: _forget_buildings())
	BuildGrid.building_upgraded.connect(
		func(_building: Node3D, _old: BuildingData, _data: BuildingData) -> void: _forget_buildings())


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		_left = INTERVAL
		_look()


# ---------------------------------------------------------------------------
# Questions
# ---------------------------------------------------------------------------

## True if a spot on the ground is in sight now.
func sees(at: Vector3) -> bool:
	if not enabled:
		return true
	return _cells[
		(clampi(int(at.z), 0, SIZE - 1) * SIZE + clampi(int(at.x), 0, SIZE - 1)) * 2 + 1] == 0


## Two bytes per cell for Swarm, of which the second is 0 where the player sees something now. Empty
## if that is everywhere.
func cells_in_sight() -> PackedByteArray:
	return _cells if enabled else PackedByteArray()


## True if the player has ever seen a cell.
func has_explored(cell: Vector2i) -> bool:
	return not enabled or (
		BuildGrid.contains(cell) and _cells[(cell.y * SIZE + cell.x) * 2 + 1] < 255)


## What an older game saved as explored can be darker than it is now.
static func _as_dark_as_now(cells: PackedByteArray) -> PackedByteArray:
	for i: int in range(1, cells.size(), 2):
		if cells[i] < 255:
			cells[i] = EXPLORED.a8
	return cells


## A picture of the map like the texture, with everything unexplored but the given parts.
static func picture_of(parts: Array[Rect2i], color: Color) -> Image:
	var result := Image.create(SIZE, SIZE, false, Image.FORMAT_LA8)
	result.fill(UNEXPLORED)
	for rows: Rect2i in parts:
		result.fill_rect(rows, color)
	return result


## What the player has ever seen, two bytes per cell. The second is 255 where that is nothing.
func explored_cells() -> PackedByteArray:
	return _explored.get_data()


## The cells of a circle around a spot, as rectangles.
static func circle_around(at: Vector3, radius: float) -> Array[Rect2i]:
	var result: Array[Rect2i] = []
	_add_circle(result, at, radius)
	return result


## The share of the map that was seen, from 0 to 1.
func explored_share() -> float:
	var count := 0
	for i: int in range(1, _cells.size(), 2):
		if _cells[i] < 255:
			count += 1
	return float(count) / (SIZE * SIZE) if enabled else 1.0


## How far a building sees from where it stands, or 0.
static func sight_of_building(building: Node3D) -> float:
	var data: BuildingData = building.get_meta("building_data")
	var sight := SightAbility.of(data)
	if sight == null or BuildGrid.is_site(building):
		return 0.0
	var territory := TerritoryAbility.of(data)
	return maxf(
		_with_reach(sight.radius, Improvements.attack_of(building), Terrain.floor_height(building)),
		territory.radius + BEYOND_TERRITORY if territory != null else 0.0
	)


static func sight_of_unit(unit: PlayerUnit) -> float:
	var sight := SightAbility.of(unit.data)
	if sight == null:
		return 0.0
	return _with_reach(sight.radius, unit.attack(), Terrain.ground_height(unit.position))


## Nobody shoots at what the player can't see.
static func _with_reach(radius: float, attack: AttackAbility, height: float) -> float:
	if attack == null or not attack.is_ranged():
		return radius
	return maxf(radius, attack.longest_reach(height) + 1.0)


# ---------------------------------------------------------------------------
# Looking
# ---------------------------------------------------------------------------

func _forget_buildings() -> void:
	_outdated = true
	_left = 0.0


func _look() -> void:
	if enabled:
		if _outdated:
			_outdated = false
			_still = _seen_by_buildings()
		var seen := _still.duplicate()
		for building: Node3D in BuildGrid.walking_buildings():
			_add_circle(seen, building.position, sight_of_building(building))
		for unit: PlayerUnit in unit_manager.units:
			_add_circle(seen, unit.position, sight_of_unit(unit))
		for rows: Rect2i in seen:
			_explored.fill_rect(rows, EXPLORED)
		_now.copy_from(_explored)
		for rows: Rect2i in seen:
			_now.fill_rect(rows, IN_SIGHT)
		_cells = _now.get_data()
	else:
		_now.fill(IN_SIGHT)
	texture.update(_now)
	if enabled:
		_find_settlements()
	for territory: Territory in map.territories:
		territory.is_known = territory.is_known or _sees_part_of(territory)


## A settlement is found as soon as one of its cells comes into sight.
func _find_settlements() -> void:
	for settlement: Settlement in map.settlements:
		if settlement.is_revealed:
			continue
		var area := settlement.area
		for i: int in range(area.get_area()):
			var cell := area.position + Vector2i(i % area.size.x, i / area.size.x)
			if _cells[(cell.y * SIZE + cell.x) * 2 + 1] == 0:
				_reveal(settlement)
				break


## True if its middle is in sight, or somewhere halfway to its edge.
func _sees_part_of(territory: Territory) -> bool:
	if sees(territory.center):
		return true
	for way: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		if sees(territory.center + way * territory.radius * 0.5):
			return true
	return false


func _reveal(settlement: Settlement) -> void:
	_found[settlement] = true
	settlement.is_revealed = true
	Terrain.show_again(settlement.cover.keys())
	settlement_found.emit(settlement)


## The circles of all buildings that stand, as rectangles that don't overlap.
func _seen_by_buildings() -> Array[Rect2i]:
	var mask := Image.create(SIZE, SIZE, false, Image.FORMAT_L8)
	var circles: Array[Rect2i] = []
	for building: Node3D in BuildGrid.standing_buildings():
		_add_circle(circles, building.position, sight_of_building(building))
	for rows: Rect2i in circles:
		mask.fill_rect(rows, Color.WHITE)
	var cells := mask.get_data()
	var result: Array[Rect2i] = []
	for y: int in range(SIZE):
		var from := cells.find(255, y * SIZE)
		while from >= 0 and from < (y + 1) * SIZE:
			var to := cells.find(0, from)
			to = (y + 1) * SIZE if to < 0 else mini(to, (y + 1) * SIZE)
			result.append(Rect2i(from - y * SIZE, y, to - from, 1))
			from = cells.find(255, to) if to < cells.size() else -1
	return result


static func _add_circle(to: Array[Rect2i], at: Vector3, radius: float) -> void:
	if radius <= 0.0:
		return
	var middle := BuildGrid.world_to_cell(at)
	for row: Rect2i in _circle(ceili(radius)):
		to.append(Rect2i(row.position + middle, row.size))


## Rows of the same width are one rectangle.
static func _circle(radius: int) -> Array[Rect2i]:
	if not _circles.has(radius):
		var rows: Array[Rect2i] = []
		for y: int in range(-radius, radius + 1):
			var half := int(sqrt((radius + 0.5) * (radius + 0.5) - y * y))
			if not rows.is_empty() and rows[-1].size.x == half * 2 + 1:
				rows[-1] = rows[-1].grow_side(SIDE_BOTTOM, 1)
			else:
				rows.append(Rect2i(-half, y, half * 2 + 1, 1))
		_circles[radius] = rows
	return _circles[radius]


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

## What has been seen. What is in sight follows from who is there, and what is known about the
## settlements and territories is saved with the map.
func save() -> Dictionary:
	return {
		"enabled": enabled, "explored": _explored.get_data(),
		"found": _found.keys().map(func(settlement: Settlement) -> int:
			return map.settlements.find(settlement)),
	}


## Look around now, for a game that is loaded while time stands still.
func look_now() -> void:
	_outdated = true
	_look()
