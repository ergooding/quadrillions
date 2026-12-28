## StandMarkers — outlines the cells that units are going to close, until they do. While the
## player plans, also those that are closed now. Created by main.gd; runs while paused.
class_name StandMarkers
extends Node3D

# Injected by main.gd before add_child.
var unit_manager: UnitManager = null
var route_preview: RoutePreview = null

var _outlines: Dictionary = {}   # PlayerUnit -> Node3D
var _shown: Dictionary = {}      # PlayerUnit -> Array[Vector2i] that its outline shows


func _process(_delta: float) -> void:
	var stands := unit_manager.planned_stands()
	var is_planning := route_preview.is_planning()
	for unit: PlayerUnit in _outlines.keys():
		if stands.get(unit) != _shown[unit]:
			_outlines[unit].queue_free()
			_outlines.erase(unit)
			_shown.erase(unit)
	for unit: PlayerUnit in stands:
		if not _outlines.has(unit):
			var outline := _outline_of(stands[unit])
			add_child(outline)
			_outlines[unit] = outline
			_shown[unit] = stands[unit]
		_outlines[unit].visible = is_planning or not BuildGrid.has_stand(unit)


## A line around cells that touch. A line that bends gets one around every cell of it.
static func _outline_of(cells: Array[Vector2i]) -> Node3D:
	var area := StandPlanner.bounds_of(cells)
	if area.get_area() == cells.size():
		var outline := Selection.make_outline(Vector2(area.size), Selection.OWN_COLOR)
		outline.position = BuildGrid.cell_to_world_center(area.position, area.size)
		return outline
	var root := Node3D.new()
	for cell: Vector2i in cells:
		var outline := Selection.make_outline(Vector2.ONE * 0.7, Selection.OWN_COLOR)
		outline.position = BuildGrid.cell_to_world_center(cell, Vector2i.ONE)
		root.add_child(outline)
	return root
