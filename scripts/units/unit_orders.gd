## UnitOrders — turns buttons, keys and clicks into orders for the selected units.
## Created by main.gd and added as a scene child (NOT an autoload).
##
## Attack and Move first wait for a click on the map. UnitManager carries the orders out.
## Work and orders never overlap: whoever gets an order is taken off its work here.
## Runs while the game is paused, so that orders can be planned.
class_name UnitOrders
extends Node

## An order can't be given, and why.
signal refused(reason: String)
## The order no longer waits for a click, given or not.
signal aiming_stopped

enum Command { NONE, ATTACK, MOVE, STOP, HOLD }

# Injected by main.gd before add_child.
var camera: Camera3D = null
var placer: BuildingPlacer = null
var selection: Selection = null
var unit_manager: UnitManager = null
var construction: Construction = null
var forestry: Forestry = null

## The order that waits for a click.
var _aiming: Command = Command.NONE


func _exit_tree() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


func _process(_delta: float) -> void:
	# The units died, or the player went on to build.
	if is_aiming() and (selection.own_units.is_empty() or placer.is_placing()):
		stop_aiming()


## True while an order waits for a click: a certain one, or any.
func is_aiming(command: Command = Command.NONE) -> bool:
	return _aiming != Command.NONE and (command == Command.NONE or command == _aiming)


func stop_aiming() -> void:
	if not is_aiming():
		return
	_aiming = Command.NONE
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	# Placing has a message of its own.
	if not placer.is_placing():
		aiming_stopped.emit()


## The selected units that can follow an order.
func able_to(command: Command) -> Array[PlayerUnit]:
	return selection.own_units.filter(func(unit: PlayerUnit) -> bool:
		match command:
			Command.ATTACK:
				return unit.weapon != null
			Command.MOVE:
				return unit.mover.can_move()
		return true)


## Give the selected units an order, or wait for a click if it needs one. Returns false
## if none of them can follow it.
func give(command: Command) -> bool:
	stop_aiming()
	var group := able_to(command)
	if group.is_empty():
		refused.emit("They can't fight." if command == Command.ATTACK else "They can't move.")
		return false
	match command:
		Command.STOP:
			_dismiss(group)
			unit_manager.order_stop(group)
		Command.HOLD:
			_dismiss(group)
			unit_manager.order_hold(group)
		_:
			_aiming = command
			Input.set_default_cursor_shape(Input.CURSOR_CROSS)
	return true


## A right click attacks the enemy it is on, if any selected unit can. Otherwise it moves
## all of them.
func right_click(screen_pos: Vector2) -> void:
	var enemy := selection.enemy_at(screen_pos)
	if enemy != null and not able_to(Command.ATTACK).is_empty():
		_attack(enemy)
	else:
		_move(screen_pos)


## While an order waits, clicks on the map belong to it. This node comes after the
## selection in the scene, so it hears of them first.
func _unhandled_input(event: InputEvent) -> void:
	if not is_aiming() or not event is InputEventMouseButton:
		return
	var button := event as InputEventMouseButton
	if button.button_index != MOUSE_BUTTON_LEFT or not button.pressed:
		return
	get_viewport().set_input_as_handled()
	var command := _aiming
	stop_aiming()
	if command == Command.MOVE:
		_move(button.position)
		return
	var enemy := selection.enemy_at(button.position)
	if enemy != null:
		_attack(enemy)
	else:
		_advance(button.position)


func _attack(enemy: HordeUnit) -> void:
	var group := able_to(Command.ATTACK)
	_dismiss(group)
	unit_manager.order_attack(group, enemy)
	selection.show_order(enemy.drawn_position(), Selection.ENEMY_COLOR)


func _advance(screen_pos: Vector2) -> void:
	var at: Variant = _ground_at(screen_pos)
	if at == null:
		return
	var group := able_to(Command.ATTACK)
	_dismiss(group)
	unit_manager.order_move(group, at, true)
	selection.show_order(at, Selection.ENEMY_COLOR)


## Send units to a spot. Workers and woodcutters take the closest work there.
func _move(screen_pos: Vector2) -> void:
	var group := able_to(Command.MOVE)
	if group.is_empty():
		refused.emit("They can't move.")
		return
	var builders: Array[PlayerUnit] = []
	var woodcutters: Array[PlayerUnit] = []
	for unit: PlayerUnit in group:
		if BuildAbility.of(unit.data) != null:
			builders.append(unit)
		elif FellAbility.of(unit.data) != null:
			woodcutters.append(unit)
	var at: Variant = _ground_at(screen_pos)
	# A click on a site means the site, not the ground seen behind it.
	var clicked := placer.building_at_screen(screen_pos)
	if clicked != null and BuildGrid.is_site(clicked):
		at = Vector3(clicked.position.x, 0.0, clicked.position.z)
	if at == null:
		return
	_dismiss(group)
	unit_manager.order_move(group, at)
	var site := construction.order(builders, at)
	var is_felling := forestry.order(woodcutters, at) and not woodcutters.is_empty()
	if site != null:
		selection.show_order(site.position, Selection.RANGE_COLOR)
	if site == null or group.size() > builders.size():
		selection.show_order(at, Selection.RANGE_COLOR if is_felling else Selection.OWN_COLOR)


func _dismiss(group: Array[PlayerUnit]) -> void:
	construction.dismiss(group)
	forestry.dismiss(group)


func _ground_at(screen_pos: Vector2) -> Variant:
	return Terrain.pick(camera.project_ray_origin(screen_pos), camera.project_ray_normal(screen_pos))
