## BuildingLooks — tells the looks of buildings what goes on: walls join up with their
## neighbors, guns turn to what they shoot at, and improvements show. Created by main.gd and
## added as a scene child (NOT an autoload). Looks only.
class_name BuildingLooks
extends Node

## The cells around one, in the order of the bits of BuildingLook.join_up.
const SIDES: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1), Vector2i(-1, -1),
	Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1),
]

# Injected by main.gd before add_child.
var tower_system: TowerSystem = null

## Set when buildings came or went, so that walls must look at their neighbors again.
var _outdated: bool = true


func _ready() -> void:
	BuildGrid.buildings_changed.connect(func() -> void: _outdated = true)
	BuildGrid.site_added.connect(
		func(_building: Node3D, _data: BuildingData, _cell: Vector2i) -> void: _outdated = true)
	BuildGrid.site_removed.connect(func(_building: Node3D) -> void: _outdated = true)
	BuildGrid.building_improved.connect(func(building: Node3D) -> void:
		BuildingLook.of(building).show_levels(Improvements.levels_of(building)))
	tower_system.fired.connect(func(building: Node3D, at: Vector3) -> void:
		BuildingLook.of(building).shoot_at(at))


func _process(_delta: float) -> void:
	if not _outdated:
		return
	_outdated = false
	var taken: Dictionary = {}   # cell -> building
	for cell: Vector2i in BuildGrid.occupied_cells():
		taken[cell] = BuildGrid.get_building(cell)
	var sites := BuildGrid.sites()
	for building: Node3D in sites:
		var area: Rect2i = BuildGrid.footprint_of(building)
		for x: int in range(area.position.x, area.end.x):
			for y: int in range(area.position.y, area.end.y):
				taken[Vector2i(x, y)] = building
	for cell: Vector2i in taken:
		var building: Node3D = taken[cell]
		var look := BuildingLook.of(building)
		if not look.joins_up():
			continue
		var sides := 0
		for i: int in range(SIDES.size()):
			var side := SIDES[i]
			# A corner only counts if there is no way around it through a cell beside both.
			var is_linked := side.x != 0 and side.y != 0 and (
				taken.has(cell + Vector2i(side.x, 0)) or taken.has(cell + Vector2i(0, side.y))
			)
			if taken.has(cell + side) and not is_linked:
				sides |= 1 << i
		look.join_up(sides)
