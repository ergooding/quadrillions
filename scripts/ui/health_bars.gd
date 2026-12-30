## HealthBars — a small bar over every building, unit and native in view while Alt is held.
## Created by main.gd.
class_name HealthBars
extends CanvasLayer

const HEIGHT: float = 10.0
## Limits for the width of a bar, in interface units.
const MIN_WIDTH: float = 18.0
const MAX_WIDTH: float = 70.0

# Injected by main.gd before add_child.
var camera: Camera3D = null
var placer: BuildingPlacer = null
var unit_manager: UnitManager = null
var horde_manager: HordeManager = null

var _canvas: Control = null


func _ready() -> void:
	layer = 0   # below the interface
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_bars)
	add_child(_canvas)


func _process(_delta: float) -> void:
	_canvas.visible = Input.is_key_pressed(KEY_ALT)
	if _canvas.visible:
		_canvas.queue_redraw()


func _draw_bars() -> void:
	for node: Node in placer.buildings_parent.get_children():
		if not node.has_meta("building_data") or BuildGrid.is_site(node):
			continue
		var data: BuildingData = node.get_meta("building_data")
		var box := placer.building_box(node)
		_draw_bar(
			box.get_center() + Vector3(0.0, box.size.y * 0.5, 0.0), box.size.x * 0.8,
			BuildGrid.get_health(node) / data.full_health()
		)
	for unit: PlayerUnit in unit_manager.units:
		_draw_bar(
			unit.shown_at(unit.position) + Vector3(0.0, unit.data.height, 0.0),
			unit.data.radius * (2.0 if unit.squad == null else 5.0), unit.hp / unit.max_health()
		)
	for enemy: HordeUnit in horde_manager.all_natives():
		if enemy.state != HordeUnit.State.DEAD and enemy.is_seen:
			_draw_bar(
				Terrain.lift(enemy.drawn_position()) + Vector3(0.0, enemy.data.height, 0.0),
				maxf(enemy.data.radius * 2.0, 0.4), enemy.hp / enemy.data.max_health
			)


## A bar above a spot, as wide as something of a width in the world would look there.
func _draw_bar(top: Vector3, world_width: float, fraction: float) -> void:
	if not camera.is_position_in_frustum(top):
		return
	var at := camera.unproject_position(top)
	var beside := camera.unproject_position(top + camera.global_basis.x * world_width)
	var width := clampf(at.distance_to(beside), MIN_WIDTH, MAX_WIDTH)
	at = TubeGlass.to_screen(at)
	UiArt.draw_health(
		_canvas, Rect2((at - Vector2(width * 0.5, HEIGHT + 4.0)).floor(), Vector2(width, HEIGHT)),
		clampf(fraction, 0.0, 1.0)
	)
