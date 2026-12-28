## StandMarkers — outlines the cells that units are going to close, until they do. While the
## player plans, also those that are closed now. Created by main.gd; runs while paused.
class_name StandMarkers
extends Node3D

# Injected by main.gd before add_child.
var unit_manager: UnitManager = null
var route_preview: RoutePreview = null

var _outlines: Dictionary = {}   # PlayerUnit -> Node3D
var _areas: Dictionary = {}      # PlayerUnit -> Rect2i that its outline shows


func _process(_delta: float) -> void:
	var stands := unit_manager.planned_stands()
	var is_planning := route_preview.is_planning()
	for unit: PlayerUnit in _outlines.keys():
		if stands.get(unit) != _areas[unit]:
			_outlines[unit].queue_free()
			_outlines.erase(unit)
			_areas.erase(unit)
	for unit: PlayerUnit in stands:
		if not _outlines.has(unit):
			var area: Rect2i = stands[unit]
			var outline := Selection.make_outline(Vector2(area.size), Selection.OWN_COLOR)
			outline.position = BuildGrid.cell_to_world_center(area.position, area.size)
			add_child(outline)
			_outlines[unit] = outline
			_areas[unit] = area
		_outlines[unit].visible = is_planning or not BuildGrid.has_stand(unit)
