## BuildArea — where the player can build: around every building with a TerritoryAbility that
## stands. Created by main.gd and added as a scene child (NOT an autoload).
##
## BuildingPlacer asks it whether a building may go somewhere, and BuildAreaPreview and the
## minimap show the same cells. What stands outside, because the building that made room for
## it is gone, stays and keeps working.
class_name BuildArea
extends Node

## Emitted when the area has become larger or smaller.
signal changed

const SIZE: int = BuildGrid.GRID_SIZE

var _sources: Dictionary = {}   # building node -> the cells it covers, as Array[Vector2i]
# 1 for every cell in the area.
var _cells: PackedByteArray = PackedByteArray()


func _init() -> void:
	_cells.resize(SIZE * SIZE)


func _ready() -> void:
	BuildGrid.building_registered.connect(
		func(building: Node3D, data: BuildingData, _cell: Vector2i) -> void: _set_source(building, data))
	BuildGrid.building_upgraded.connect(
		func(building: Node3D, _old: BuildingData, data: BuildingData) -> void:
			if not BuildGrid.is_walking(building):
				_set_source(building, data))
	BuildGrid.building_unregistered.connect(
		func(building: Node3D, _data: BuildingData) -> void: _set_source(building, null))
	# One that walks takes its territory along only when it stands again.
	BuildGrid.building_lifted.connect(
		func(building: Node3D, _data: BuildingData) -> void: _set_source(building, null))
	BuildGrid.building_settled.connect(
		func(building: Node3D, data: BuildingData, _cell: Vector2i) -> void: _set_source(building, data))


## True if the player can build on a cell, as far as the area goes.
func has_cell(cell: Vector2i) -> bool:
	return BuildGrid.contains(cell) and _cells[cell.y * SIZE + cell.x] == 1


## True if all of a footprint is in the area.
func covers(footprint: Rect2i) -> bool:
	for x: int in range(footprint.position.x, footprint.end.x):
		for y: int in range(footprint.position.y, footprint.end.y):
			if not has_cell(Vector2i(x, y)):
				return false
	return true


## The whole area, with 1 for every cell in it, row by row.
func cells() -> PackedByteArray:
	return _cells


## The cells that a building covers, or would cover, with its middle at a spot. None if it has
## no territory.
static func territory_of(data: BuildingData, center: Vector3) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var territory := TerritoryAbility.of(data)
	if territory == null:
		return result
	var middle := Vector2(center.x, center.z) / BuildGrid.CELL_SIZE
	var reach := Vector2.ONE * territory.radius
	var from := Vector2i((middle - reach).floor()).clamp(Vector2i.ZERO, Vector2i.ONE * SIZE)
	var to := Vector2i((middle + reach).ceil()).clamp(Vector2i.ZERO, Vector2i.ONE * SIZE)
	for y: int in range(from.y, to.y):
		for x: int in range(from.x, to.x):
			if middle.distance_to(Vector2(x + 0.5, y + 0.5)) <= territory.radius:
				result.append(Vector2i(x, y))
	return result


## Count the territory of a building as its type has it, or with null no longer.
func _set_source(building: Node3D, data: BuildingData) -> void:
	var covered: Array[Vector2i] = []
	if data != null:
		covered = territory_of(data, building.position)
	if covered.is_empty() and not _sources.has(building):
		return
	_sources.erase(building)
	if not covered.is_empty():
		_sources[building] = covered
	_cells.fill(0)
	for source: Node3D in _sources:
		for cell: Vector2i in _sources[source]:
			_cells[cell.y * SIZE + cell.x] = 1
	changed.emit()
