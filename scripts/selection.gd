## Selection — click a building, an enemy or one of your units to select it.
## Dragging a box selects everything in it, Shift adds to the selection or takes
## something out, and a double click or Ctrl selects everything of the same type in view.
## Buildings that can walk, such as the Juggernaut, can be selected together with units.
## If several types are selected, one of them leads: its commands show, and Tab goes on to
## the next. Selections can be kept under a number.
## Keeps the current selection, marks it on the ground, and lets go of things when
## they are removed or killed.
class_name Selection
extends Node3D

## Emitted when something is selected or let go of.
signal changed

const OWN_COLOR := Color(0.3, 1.0, 0.3)
const ENEMY_COLOR := Color(1.0, 0.25, 0.2)
const RANGE_COLOR := Color(1.0, 0.85, 0.35)
const MARKER_HEIGHT: float = 0.04
## Extra room around an enemy when clicking, in world units.
const UNIT_CLICK_MARGIN: float = 0.25
## How far the cursor may slip during a click before it drags a box, in interface units.
const CLICK_SLIP: float = 6.0

# Injected by main.gd before add_child.
var camera: Camera3D = null
var placer: BuildingPlacer = null
var horde_manager: HordeManager = null
var unit_manager: UnitManager = null
var training: Training = null
var forestry: Forestry = null

## What is selected. At most one of these has anything in it, except that buildings that can
## walk go together with units.
var buildings: Array[Node3D] = []
var units: Array[HordeUnit] = []
var own_units: Array[PlayerUnit] = []

## The one that leads the selection, if it is of that kind, or else null.
var building: Node3D:
	get:
		return _lead if _lead is Node3D else null
var unit: HordeUnit:
	get:
		return _lead if _lead is HordeUnit else null
var own_unit: PlayerUnit:
	get:
		return _lead if _lead is PlayerUnit else null

## One of what is selected, whose type leads. Null if nothing is.
var _lead: Variant = null
## Number -> Array of what is kept under it.
var _groups: Dictionary = {}
## Number -> cell -> id of the building that was kept there. One of the same kind that is built
## there later takes the place of one that is gone. Those that can walk have no place.
var _group_places: Dictionary = {}

## The meshes of outlines: footprint -> Mesh
static var _outlines: Dictionary = {}

var _markers: Dictionary = {}   # selected thing -> Node3D
var _flags: Dictionary = {}     # selected building that trains units -> Node3D
## The areas around a building or unit, if it is the only one selected, and the one
## among them that shows how far it can shoot.
var _range_marks: Node3D = null
var _range: RangeOutline = null
var _shown_attack: AttackAbility = null

## Where the left button went down, while it is held.
var _pressed: bool = false
var _press_at: Vector2 = Vector2.ZERO
var _cursor: Vector2 = Vector2.ZERO
var _drawing_box: bool = false
var _box: Control = null


func _ready() -> void:
	placer.building_removed.connect(_on_building_gone.unbind(1))
	BuildGrid.building_destroyed.connect(_on_building_gone)
	BuildGrid.building_registered.connect(_on_building_registered)
	# The next level may reach further.
	BuildGrid.building_upgraded.connect(
		func(node: Node3D, _old_data: BuildingData, _data: BuildingData) -> void:
			if buildings.has(node):
				_unmark(node)
				_refresh_marks())
	BuildGrid.site_changed.connect(func(node: Node3D, _data: BuildingData) -> void:
		if buildings.has(node):
			_unmark(node)
			_refresh_marks())
	BuildGrid.building_improved.connect(func(node: Node3D) -> void:
		if buildings.has(node):
			_show_range())
	Progress.assets_changed.connect(func() -> void:
		if _range != null:
			_show_range())
	Terrain.reshaped.connect(func(_area: Rect2i) -> void: _update_range(true))

	# Below the interface.
	var layer := CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	_box = Control.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.visible = false
	_box.draw.connect(func() -> void:
		var area := Rect2(Vector2.ZERO, _box.size)
		_box.draw_rect(area, Color(OWN_COLOR, 0.12))
		_box.draw_rect(area, OWN_COLOR, false, 2.0))
	layer.add_child(_box)


func clear() -> void:
	_select([])


## Everything selected, whatever kind it is.
func all() -> Array:
	var result: Array = []
	result.append_array(own_units)
	result.append_array(buildings)
	result.append_array(units)
	return result


## The selected buildings that can walk.
func walkers() -> Array[Node3D]:
	return buildings.filter(can_walk)


## True for a finished building that can walk.
static func can_walk(building: Node3D) -> bool:
	return (
		MoveAbility.of(building.get_meta("building_data")) != null
		and not BuildGrid.is_site(building))


## The selected buildings that take commands: those of the type that leads.
func leading_buildings() -> Array[Node3D]:
	var first := building
	return buildings.filter(func(node: Node3D) -> bool: return _are_alike(node, first))


## One of each type that is selected. Buildings at different levels are different types, those
## of their improvements included.
func types() -> Array:
	return subgroups().map(func(things: Array) -> Variant: return things[0])


## All that is selected, with one array for each type.
func subgroups() -> Array[Array]:
	var result: Array[Array] = []
	var built: Array[Array] = []
	for node: Node3D in buildings:
		var home := built.filter(func(things: Array) -> bool: return _are_alike(things[0], node))
		if home.is_empty():
			built.append([node])
		else:
			home[0].append(node)
	# There can be thousands of natives, so these are told apart by their data alone.
	var by_data: Dictionary = {}
	for list: Array in [own_units, units]:
		for thing: Variant in list:
			if not by_data.has(thing.data):
				by_data[thing.data] = []
			by_data[thing.data].append(thing)
	result.assign(by_data.values())
	result.append_array(built)
	return result


## All that is selected of the same type as something.
func alike(first: Variant) -> Array:
	return all().filter(func(thing: Variant) -> bool: return _are_alike(thing, first))


## The one of what is selected whose type leads, or null.
func leader() -> Variant:
	return _lead


## Have the next type lead, or with step -1 the one before.
func lead_next(step: int) -> void:
	var found := types()
	if found.size() < 2:
		return
	var at := 0
	for i: int in range(found.size()):
		if _are_alike(found[i], _lead):
			at = i
	_lead = found[posmod(at + step, found.size())]
	changed.emit()


## An icon of the selection was clicked. If its type doesn't lead yet, it does now. Otherwise only
## what the icon stands for stays selected. With Shift, that is what goes.
func pick(things: Array, with_shift: bool) -> void:
	var there := all()
	things = things.filter(func(thing: Variant) -> bool: return there.has(thing))
	if things.is_empty():
		return
	if with_shift:
		_select(there.filter(func(thing: Variant) -> bool: return not things.has(thing)))
	elif not _are_alike(things[0], _lead):
		_lead = things[0]
		changed.emit()
	else:
		_select(things)


## Select one thing.
func select(thing: Variant) -> void:
	_select([thing])


## Where the selection is, as the middle of it.
func center() -> Vector3:
	var sum := Vector3.ZERO
	var things := all()
	for thing: Variant in things:
		sum += _ground_position(thing)
	return sum / maxi(things.size(), 1)


# ---------------------------------------------------------------------------
# Groups
# ---------------------------------------------------------------------------

## Keep the selected units or buildings under a number, or add them to those there. Returns
## how many it has now. Natives can't be kept. The one that leads comes first, so that its
## commands show again.
func keep_group(number: int, add: bool) -> int:
	if building == null and own_unit == null:
		return 0
	var things := _joined(_group(number) if add else [_lead], all())
	var places: Dictionary = _group_places.get(number, {}) if add else {}
	for thing: Variant in things:
		if thing is Node3D and not can_walk(thing):
			places[BuildGrid.footprint_of(thing).position] = _id_of(thing)
	_groups[number] = things
	_group_places[number] = places
	return things.size()


## Select what is kept under a number. Returns false if there is nothing.
func select_group(number: int) -> bool:
	var things := _group(number)
	if things.is_empty():
		return false
	_select(things)
	return true


## What is kept under a number and still there, or there again.
func _group(number: int) -> Array:
	var result: Array = _groups.get(number, []).filter(func(thing: Variant) -> bool:
		return (
			is_instance_valid(thing) and _is_there(thing)
			and not (thing is Node3D and not thing.is_inside_tree())
		))
	var known: Dictionary = {}
	for thing: Variant in result:
		known[thing] = true
	var places: Dictionary = _group_places.get(number, {})
	for cell: Vector2i in places:
		var there := BuildGrid.get_building(cell)
		if there == null:
			there = BuildGrid.site_at(cell)
		if (
			there != null and not known.has(there) and _id_of(there) == places[cell]
			and BuildGrid.footprint_of(there).position == cell
		):
			known[there] = true
			result.append(there)
	return result


static func _id_of(building_node: Node3D) -> String:
	return (building_node.get_meta("building_data") as BuildingData).id


func _process(_delta: float) -> void:
	if _pressed and placer.is_placing():
		cancel_box()
	var living := all().filter(func(thing: Variant) -> bool: return _is_there(thing))
	if living.size() < _markers.size():
		_select(living)
	for thing: Variant in _markers:
		if thing is Node3D and not BuildGrid.is_walking(thing):
			continue   # there can be hundreds of walls, and they stay where they are
		_markers[thing].position = _ground_position(thing)
		if thing is PlayerUnit and thing.squad != null:
			_mark_members(_markers[thing], thing)
	for trainer: Node3D in _flags:
		_flags[trainer].position = training.rally_of(trainer)
		_flags[trainer].get_node("ClearingRing").visible = forestry.is_clearing(trainer)
	_update_range()


func _update_range(ground_changed: bool = false) -> void:
	if _range == null:
		return
	if own_unit != null and own_unit.attack() != _shown_attack:
		_show_range()   # it has dug in, or left
		return
	if building != null:
		_range.show_reach(building.position, Terrain.floor_height(building), ground_changed)
	elif own_unit != null:
		_range.show_reach(
			own_unit.position, Terrain.ground_height(own_unit.position), ground_changed
		)


## Show for a moment where units have been sent: RANGE_COLOR for work, ENEMY_COLOR to
## fight, or OWN_COLOR only to walk there.
func show_order(at: Vector3, color: Color) -> void:
	var ring := make_ring(0.8, 0.08, color)
	ring.position = Vector3(at.x, 0.0, at.z)
	# Units can be sent where nobody has been.
	(ring as MeshInstance3D).material_override = Terrain.marker_material(color, true)
	add_child(ring)
	var tween := ring.create_tween()
	tween.tween_property(ring, "scale", Vector3(0.3, 1.0, 0.3), 0.6)
	tween.tween_callback(ring.queue_free)


# ---------------------------------------------------------------------------
# Mouse
# ---------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	# While placing, clicks belong to the placer.
	if placer.is_placing() or not event is InputEventMouseButton:
		return
	var button := event as InputEventMouseButton
	if button.button_index != MOUSE_BUTTON_LEFT or not button.pressed:
		return
	if button.double_click or button.is_command_or_control_pressed():
		_select_alike_at(button.position, button.shift_pressed)
	else:
		_pressed = true
		_press_at = button.position
		_cursor = button.position


# The rest of a click or drag is read here, because _unhandled_input never hears of
# it when the cursor is over a panel.
func _input(event: InputEvent) -> void:
	if not _pressed:
		return
	if event is InputEventMouseMotion:
		_cursor = (event as InputEventMouseMotion).position
		_drawing_box = _drawing_box or _cursor.distance_to(_press_at) > CLICK_SLIP
		_show_box()
	elif event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index != MOUSE_BUTTON_LEFT or button.pressed:
			return
		_cursor = button.position
		var was_box := _drawing_box
		cancel_box()
		if placer.is_placing():
			return
		if was_box:
			_select_in_box(_box_area(), button.shift_pressed)
		else:
			_select_at(button.position, button.shift_pressed)


## True while a box is being dragged out.
func is_drawing_box() -> bool:
	return _drawing_box


## Give up the box being dragged. The selection stays as it is.
func cancel_box() -> void:
	_pressed = false
	_drawing_box = false
	_show_box()


func _box_area() -> Rect2:
	return Rect2(_press_at, _cursor - _press_at).abs()


func _show_box() -> void:
	_box.visible = _drawing_box
	_box.position = _box_area().position
	_box.size = _box_area().size
	_box.queue_redraw()


func _select_at(screen_pos: Vector2, add: bool) -> void:
	var clicked: Variant = _thing_at(screen_pos)
	if not add:
		var found: Array = [] if clicked == null else [clicked]
		if clicked is PlayerUnit:
			# An army that is dug in is one thing. Whoever was clicked leads.
			for unit: PlayerUnit in unit_manager.army_of(clicked):
				if unit != clicked:
					found.append(unit)
		_select(found)
	elif clicked != null:
		var things := all()
		if things.has(clicked):
			things.erase(clicked)
			_select(things)
		else:
			_add([clicked])


## Select everything in view that is like the thing at a screen position. Of walls, only those
## that are down as well, or only those that stand.
func _select_alike_at(screen_pos: Vector2, add: bool) -> void:
	var clicked: Variant = _thing_at(screen_pos)
	if clicked == null:
		if not add:
			clear()
		return
	# The one clicked comes first.
	var found: Array = [clicked]
	for thing: Variant in _all_things():
		if (
			not is_same(thing, clicked) and _are_alike(thing, clicked)
			and _is_lowered(thing) == _is_lowered(clicked) and _is_in_view(thing)
		):
			found.append(thing)
	if add:
		_add(found)
	else:
		_select(found)


## Select what is in a box on the screen: your units and the buildings that can walk if there
## are any, or else buildings, or else enemies.
func _select_in_box(area: Rect2, add: bool) -> void:
	var own: Array = []
	var walking: Array = []
	var built: Array = []
	var enemies: Array = []
	for thing: Variant in _all_things():
		var center := _body_of(thing).get_center()
		if camera.is_position_behind(center) or not area.has_point(
				TubeGlass.to_screen(camera.unproject_position(center))):
			continue
		if not _is_in_view(thing):
			continue
		if thing is PlayerUnit:
			own.append(thing)
		elif thing is HordeUnit:
			enemies.append(thing)
		elif can_walk(thing):
			walking.append(thing)
		else:
			built.append(thing)
	own.append_array(walking)
	var found := own if not own.is_empty() else (built if not built.is_empty() else enemies)
	if add:
		_add(found)
	else:
		_select(found)


# ---------------------------------------------------------------------------
# What can be selected
# ---------------------------------------------------------------------------

func _all_things() -> Array:
	var result: Array = []
	result.append_array(unit_manager.units)
	result.append_array(horde_manager.all_natives())
	for node: Node in placer.buildings_parent.get_children():
		if node.has_meta("building_data"):
			result.append(node)
	return result.filter(func(thing: Variant) -> bool: return _is_there(thing))


## The thing drawn at a screen position, or null. Whichever is nearest covers the others.
func _thing_at(screen_pos: Vector2) -> Variant:
	var found: Variant = placer.building_at_screen(screen_pos)
	var nearest := INF
	if found != null:
		nearest = placer.distance_to_building(found, screen_pos)
	var in_picture := TubeGlass.to_picture(screen_pos)
	for thing: Variant in _all_things():
		if thing is Node3D:
			continue
		var spots := PackedVector3Array([_ground_position(thing)])
		if thing is PlayerUnit:
			spots = thing.bodies()
		for spot: Vector3 in spots:
			var distance := _distance_to_unit(
				in_picture, Terrain.lift(spot), thing.data.radius, thing.data.height
			)
			if distance < nearest:
				nearest = distance
				found = thing
	return found


## The enemy drawn at a screen position, or null.
func enemy_at(screen_pos: Vector2) -> HordeUnit:
	var found: Variant = _thing_at(screen_pos)
	return found if found is HordeUnit else null


## False once something has been killed or removed, or is out of sight.
func _is_there(thing: Variant) -> bool:
	if thing is HordeUnit:
		return thing.state != HordeUnit.State.DEAD and thing.is_seen
	if thing is PlayerUnit:
		return thing.is_alive()
	return true   # buildings say so themselves; see _on_building_gone


## True for two things of the same type. Every level of a building is a type of its own, and so
## is every combination of its improvements. One that is not finished yet is not like one that is.
static func _are_alike(a: Variant, b: Variant) -> bool:
	if a is Node3D and b is Node3D:
		return (
			a.get_meta("building_data") == b.get_meta("building_data")
			and BuildGrid.is_site(a) == BuildGrid.is_site(b)
			and Improvements.have_same_levels(a, b)
		)
	return not a is Node3D and not b is Node3D and a.data == b.data


## Whether it is a wall that is down. One that still goes down stands, and one that waits to come
## up is down, which is how they look.
static func _is_lowered(thing: Variant) -> bool:
	return thing is Node3D and BuildGrid.is_lowered(thing)


## The first things and those of the others that can be selected together with them. Natives
## only go with natives, and units and other buildings only with buildings that can walk.
static func _joined(first: Array, others: Array) -> Array:
	var result: Array = []
	var known: Dictionary = {}   # there can be hundreds of walls
	var has_natives := false
	var has_units := false
	var has_fixed := false
	for thing: Variant in first + others:
		var is_native := thing is HordeUnit
		var is_unit := thing is PlayerUnit
		var is_fixed: bool = thing is Node3D and not can_walk(thing)
		if (
			known.has(thing) or (not result.is_empty() and is_native != has_natives)
			or (is_unit and has_fixed) or (is_fixed and has_units)
		):
			continue
		result.append(thing)
		known[thing] = true
		has_natives = has_natives or is_native
		has_units = has_units or is_unit
		has_fixed = has_fixed or is_fixed
	return result


## Where the marker of something goes.
func _ground_position(thing: Variant) -> Vector3:
	if thing is HordeUnit:
		return thing.shown_position()
	return Vector3(thing.position.x, 0.0, thing.position.z)


## The space something takes up as it is drawn.
func _body_of(thing: Variant) -> AABB:
	if thing is Node3D:
		return placer.building_box(thing)
	var radius: float = thing.data.radius
	var spots := PackedVector3Array([_ground_position(thing)])
	if thing is PlayerUnit:
		spots = thing.bodies()
	var result := AABB()
	for i: int in range(spots.size()):
		var body := AABB(
			Terrain.lift(spots[i]) - Vector3(radius, 0.0, radius),
			Vector3(radius * 2.0, thing.data.height, radius * 2.0)
		)
		result = body if i == 0 else result.merge(body)
	return result


## True if any of it is on the part of the screen that shows the map.
func _is_in_view(thing: Variant) -> bool:
	var body := _body_of(thing)
	var on_screen := Rect2()
	var is_first := true
	for i: int in range(8):
		var corner := body.get_endpoint(i)
		if camera.is_position_behind(corner):
			continue
		var at := TubeGlass.to_screen(camera.unproject_position(corner))
		on_screen = Rect2(at, Vector2.ZERO) if is_first else on_screen.expand(at)
		is_first = false
	return not is_first and HUD.shows_map_in(on_screen, get_viewport().get_visible_rect().size)


## Distance from the camera to a unit drawn at a place of its picture, or INF if it
## is somewhere else.
func _distance_to_unit(in_picture: Vector2, feet: Vector3, radius: float, height: float) -> float:
	var from := camera.project_ray_origin(in_picture)
	var to := from + camera.project_ray_normal(in_picture) * 400.0
	var head := feet + Vector3(0.0, height, 0.0)
	var points := Geometry3D.get_closest_points_between_segments(from, to, feet, head)
	if points[0].distance_to(points[1]) > radius + UNIT_CLICK_MARGIN:
		return INF
	return from.distance_to(points[1])


# ---------------------------------------------------------------------------
# The selection
# ---------------------------------------------------------------------------

## Add things to the selection. Those that don't go with what is selected are left out.
func _add(things: Array) -> void:
	_select(_joined(all(), things))


## Select these things, which go together, in place of what was selected.
func _select(things: Array) -> void:
	if things == all():
		return
	var had_units := not own_units.is_empty()
	buildings.clear()
	units.clear()
	own_units.clear()
	for thing: Variant in things:
		if thing is HordeUnit:
			units.append(thing)
		elif thing is PlayerUnit:
			own_units.append(thing)
		else:
			buildings.append(thing)
	# The leader stays while it is selected.
	if not things.any(func(thing: Variant) -> bool: return is_same(thing, _lead)):
		_lead = null if things.is_empty() else things[0]
	# Units that join a walking building lead, because their orders are for everybody.
	if not had_units and not own_units.is_empty() and own_unit == null:
		_lead = own_units[0]
	_refresh_marks()
	changed.emit()


## Mark what is selected on the ground, and nothing else.
func _refresh_marks() -> void:
	var things := all()
	var wanted: Dictionary = {}
	for thing: Variant in things:
		wanted[thing] = true
	for thing: Variant in _markers.keys():
		if not wanted.has(thing):
			_unmark(thing)
	# Things of one type share their meshes, because there can be hundreds.
	var made: Dictionary = {}   # [data of the type, which way it faces] -> Node3D
	for thing: Variant in things:
		if _markers.has(thing):
			continue
		var data: Resource = thing.get_meta("building_data") if thing is Node3D else thing.data
		var kind := [data, BuildGrid.facing_of(thing) if thing is Node3D else 0]
		made[kind] = made[kind].duplicate() if made.has(kind) else _make_mark(thing, data)
		var marker: Node3D = made[kind]
		marker.position = _ground_position(thing)
		add_child(marker)
		_markers[thing] = marker
		if thing is Node3D and TrainAbility.of(data) != null and not BuildGrid.is_site(thing):
			_add_flag(thing)
	_show_range()


func _make_mark(thing: Variant, data: Resource) -> Node3D:
	if thing is Node3D:
		var type := data as BuildingData
		var outline := make_outline(Vector2(BuildGrid.size_of(thing)), OWN_COLOR)
		# What shoots or walks turns by itself.
		if type.has_front() and AttackAbility.of(type) == null and MoveAbility.of(type) == null:
			outline.add_child(FrontMark.new(type, BuildGrid.facing_of(thing)))
		return outline
	if data is UnitData and data.members > 1:
		# One ring for each member, which _mark_members puts in place.
		var root := Node3D.new()
		for i: int in range(data.members):
			root.add_child(make_ring(data.radius + 0.05, 0.04, OWN_COLOR))
		return root
	return make_ring(thing.data.radius + 0.15, 0.06, ENEMY_COLOR if thing is HordeUnit else OWN_COLOR)


func _mark_members(marker: Node3D, unit: PlayerUnit) -> void:
	for i: int in range(unit.data.members):
		var ring := marker.get_child(i) as Node3D
		ring.visible = i < unit.squad.members.size()
		if ring.visible:
			ring.position = unit.squad.members[i].position - marker.position
			ring.position.y = MARKER_HEIGHT


func _unmark(thing: Variant) -> void:
	_markers[thing].queue_free()
	_markers.erase(thing)
	if _flags.has(thing):
		_flags[thing].queue_free()
		_flags.erase(thing)


## Show the areas around a thing that is selected on its own. For a whole group they
## would cover each other.
func _show_range() -> void:
	if is_instance_valid(_range_marks):
		_range_marks.queue_free()
	_range_marks = null
	_range = null
	_shown_attack = null if own_unit == null else own_unit.attack()
	var things := all()
	if things.size() != 1 or things[0] is HordeUnit:
		return
	_range_marks = Node3D.new()
	_range = add_ability_marks(
		_range_marks, building.get_meta("building_data") if building != null else own_unit.data,
		Improvements.attack_of(building) if building != null else own_unit.attack()
	)
	_markers[things[0]].add_child(_range_marks)
	_update_range()


## A selected site has been finished.
func _on_building_registered(node: Node3D, data: BuildingData, _cell: Vector2i) -> void:
	if buildings.has(node) and TrainAbility.of(data) != null and not _flags.has(node):
		_add_flag(node)


func _on_building_gone(node: Node3D, _data: BuildingData) -> void:
	if buildings.has(node):
		var things := all()
		things.erase(node)
		_select(things)


func _add_flag(node: Node3D) -> void:
	var flag := _make_flag()
	flag.position = training.rally_of(node)
	add_child(flag)
	_flags[node] = flag


## A flag on a pole, with a ring at its foot.
func _make_flag() -> Node3D:
	var root := make_ring(0.35, 0.05, OWN_COLOR)
	var pole := BoxMesh.new()
	pole.size = Vector3(0.07, 1.8, 0.07)
	root.add_child(_make_marker(pole, Vector3(0.0, 0.9, 0.0), Color(0.8, 0.8, 0.75)))
	var cloth := BoxMesh.new()
	cloth.size = Vector3(0.75, 0.42, 0.04)
	root.add_child(_make_marker(cloth, Vector3(0.4, 1.55, 0.0), OWN_COLOR))
	# Around the forest that is to be cleared, if any.
	var ring := make_ring(Forestry.REACH + 0.5, 0.08, RANGE_COLOR)
	ring.name = "ClearingRing"
	ring.position = Vector3.ZERO
	ring.visible = false
	root.add_child(ring)
	return root


## A ring lying on the ground. Markers stay at y = 0 and are drawn at the ground's height.
static func make_ring(radius: float, thickness: float, color: Color) -> Node3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - thickness
	mesh.outer_radius = radius + thickness
	mesh.rings = 64
	mesh.ring_segments = 4
	return _make_marker(mesh, Vector3(0.0, MARKER_HEIGHT, 0.0), color)


## Show how far a building or unit can shoot. Returns the outline, which still has to be
## told where it is, or null.
static func add_ability_marks(marker: Node3D, data: EntityData, attack: AttackAbility) -> RangeOutline:
	var outline: RangeOutline = null
	if attack != null and attack.is_ranged():
		outline = RangeOutline.new(attack, RANGE_COLOR)
		marker.add_child(outline)
	return outline


## Four bars around an area. They are one mesh, because hundreds of walls can be selected.
static func make_outline(footprint: Vector2, color: Color) -> Node3D:
	if not _outlines.has(footprint):
		_outlines[footprint] = _make_outline_mesh(footprint)
	return _make_marker(_outlines[footprint], Vector3.ZERO, color)


static func _make_outline_mesh(footprint: Vector2) -> Mesh:
	var tool := SurfaceTool.new()
	var thickness := 0.12
	var half := footprint * 0.5 + Vector2.ONE * 0.12
	for side: float in [-1.0, 1.0]:
		var along_x := BoxMesh.new()
		along_x.size = Vector3(half.x * 2.0 + thickness, 0.06, thickness)
		along_x.subdivide_width = ceili(half.x * 2.0) * 4
		tool.append_from(
			along_x, 0, Transform3D(Basis.IDENTITY, Vector3(0.0, MARKER_HEIGHT, half.y * side)))
		var along_z := BoxMesh.new()
		along_z.size = Vector3(thickness, 0.06, half.y * 2.0 + thickness)
		along_z.subdivide_depth = ceili(half.y * 2.0) * 4
		tool.append_from(
			along_z, 0, Transform3D(Basis.IDENTITY, Vector3(half.x * side, MARKER_HEIGHT, 0.0)))
	return tool.commit()


static func _make_marker(mesh: Mesh, at: Vector3, color: Color) -> MeshInstance3D:
	var marker := MeshInstance3D.new()
	marker.mesh = mesh
	marker.material_override = Terrain.marker_material(color)
	marker.extra_cull_margin = 20.0
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.position = at
	return marker


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

## What is kept under the numbers.
func save(links: SaveLinks) -> Dictionary:
	var result: Dictionary = {}
	for number: int in _groups:
		result[number] = _group(number).map(links.number_of).filter(
			func(link: int) -> bool: return link != SaveLinks.NONE)
	return {"things": result, "places": _group_places}


func restore(saved: Dictionary, links: SaveLinks) -> void:
	# Older ones have nothing but the things.
	var things: Dictionary = saved.get("things", saved)
	for number: int in things:
		_groups[number] = things[number].map(links.thing)
	_group_places = saved.get("places", {})
