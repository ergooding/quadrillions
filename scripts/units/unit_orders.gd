## UnitOrders — turns buttons, keys and clicks into orders for the selected units.
## Created by main.gd and added as a scene child (NOT an autoload).
##
## Attack, Move and Patrol first wait for a click on the map or the minimap. With Shift held,
## an order comes after those a unit already has. UnitManager carries the orders out.
## Work and orders never overlap: whoever gets an order is taken off its work here.
## Runs while the game is paused, so that orders can be planned.
class_name UnitOrders
extends Node

## An order can't be given, and why.
signal refused(reason: String)
## The order no longer waits for a click, given or not.
signal aiming_stopped
## The spot for the selected buildings, after wait_for_buildings.
signal building_spot_picked(at: Vector3)

## BUILDING_SPOT is for buildings: the click says where to gather or walk.
enum Command { NONE, ATTACK, MOVE, STOP, HOLD, PATROL, TURN, BUILDING_SPOT }


## An order that one unit carries out now or later.
class Order:
	var command: Command
	var at: Vector3
	## Which place around the spot is this unit's.
	var place: int
	## What to attack, or null.
	var enemy: HordeUnit

	func _init(p_command: Command, p_at: Vector3, p_place: int, p_enemy: HordeUnit) -> void:
		command = p_command
		at = p_at
		place = p_place
		enemy = p_enemy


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
	var is_anybody_there := (
		not selection.buildings.is_empty() if _aiming == Command.BUILDING_SPOT
		else not selection.own_units.is_empty()
	)
	if is_aiming() and (not is_anybody_there or placer.is_placing()):
		stop_aiming()
	for unit: PlayerUnit in unit_manager.units:
		if not unit.queued.is_empty() and unit.is_alive() and not _is_busy(unit):
			# Carrying out an order drops the ones after it, so hold on to them.
			var later := unit.queued
			var next: Order = later.pop_front()
			_carry_out(unit, next)
			unit.queued = later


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
			Command.MOVE, Command.PATROL:
				return unit.mover.can_move()
			Command.TURN:
				return unit.block != null
		return true)


## Give the selected units an order, or wait for a click if it needs one. Returns false
## if none of them can follow it.
func give(command: Command) -> bool:
	stop_aiming()
	var group := able_to(command)
	if group.is_empty():
		var reason := "They can't move."
		if command == Command.ATTACK:
			reason = "They can't fight."
		elif command == Command.TURN:
			reason = "They don't stand in a line."
		refused.emit(reason)
		return false
	match command:
		Command.TURN:
			_dismiss(group)
			unit_manager.order_turn(group)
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


## Wait for a click that says where the selected buildings gather their units or walk to.
func wait_for_buildings() -> void:
	stop_aiming()
	_aiming = Command.BUILDING_SPOT
	Input.set_default_cursor_shape(Input.CURSOR_CROSS)


## A right click attacks the enemy it is on, if any selected unit can. Otherwise it moves
## all of them.
func right_click(screen_pos: Vector2) -> void:
	var enemy := selection.enemy_at(screen_pos)
	if enemy != null and not able_to(Command.ATTACK).is_empty():
		_order(Command.ATTACK, enemy.drawn_position(), enemy)
		return
	var at: Variant = _spot_at(screen_pos)
	if at != null:
		_order(Command.MOVE, at)


## Give the order that waits, or else Move, for a spot picked on the minimap.
func order_at(at: Vector3) -> void:
	var command := _aiming if is_aiming() else Command.MOVE
	_aim_done()
	if command == Command.BUILDING_SPOT:
		building_spot_picked.emit(at)
	else:
		_order(command, at)


## While an order waits, clicks on the map belong to it. This node comes after the
## selection in the scene, so it hears of them first.
func _unhandled_input(event: InputEvent) -> void:
	if not is_aiming() or not event is InputEventMouseButton:
		return
	var button := event as InputEventMouseButton
	if button.button_index != MOUSE_BUTTON_LEFT or not button.pressed:
		return
	get_viewport().set_input_as_handled()
	var enemy := selection.enemy_at(button.position) if _aiming == Command.ATTACK else null
	if enemy != null:
		_aim_done()
		_order(Command.ATTACK, enemy.drawn_position(), enemy)
		return
	var at: Variant = _spot_at(button.position)
	if at != null:
		order_at(at)


## The order got its click. With Shift held it goes on, for a row of them.
func _aim_done() -> void:
	if _aiming == Command.BUILDING_SPOT or not _is_queueing():
		stop_aiming()


static func _is_queueing() -> bool:
	return Input.is_key_pressed(KEY_SHIFT)


## Give an order to every selected unit that can follow it. Attack without an enemy is to
## fight the way there.
func _order(command: Command, at: Vector3, enemy: HordeUnit = null) -> void:
	var group := able_to(command)
	if group.is_empty():
		refused.emit("They can't fight." if command == Command.ATTACK else "They can't move.")
		return
	var works: Dictionary = {}   # spot -> true
	var is_all_work := true
	if command == Command.MOVE or (command == Command.ATTACK and enemy == null):
		var leaving := group.filter(func(unit: PlayerUnit) -> bool:
			return not (_is_queueing() and _is_busy(unit)))
		unit_manager.make_room_for(leaving)
	for i: int in range(group.size()):
		var unit := group[i]
		var order := Order.new(command, at, i, enemy)
		if _is_queueing() and _is_busy(unit):
			unit.queued.append(order)
			is_all_work = false
			continue
		var work: Variant = _carry_out(unit, order)
		if work != null:
			works[work] = true
		else:
			is_all_work = false
	for work: Vector3 in works:
		selection.show_order(work, Selection.RANGE_COLOR)
	if not is_all_work:
		selection.show_order(
			at, Selection.ENEMY_COLOR if command == Command.ATTACK else Selection.OWN_COLOR)


## Returns where the unit goes to work, or null if it doesn't. Workers and woodcutters take
## the closest work to where they are sent.
func _carry_out(unit: PlayerUnit, order: Order) -> Variant:
	var alone: Array[PlayerUnit] = [unit]
	if order.enemy != null and order.enemy.state == HordeUnit.State.DEAD:
		return null
	_dismiss(alone)
	match order.command:
		Command.ATTACK:
			if order.enemy != null:
				unit_manager.order_attack(alone, order.enemy)
			else:
				unit_manager.order_move(alone, order.at, true, order.place)
		Command.PATROL:
			unit_manager.order_patrol(alone, order.at, order.place)
		Command.MOVE:
			unit_manager.order_move(alone, order.at, false, order.place)
			if BuildAbility.of(unit.data) != null:
				var site := construction.order(alone, order.at)
				if site != null:
					return site.position
			elif FellAbility.of(unit.data) != null and forestry.order(alone, order.at):
				return order.at
	return null


## True until a unit has done what it was told last. A patrol never ends by itself, so the
## next order ends it.
func _is_busy(unit: PlayerUnit) -> bool:
	return (
		(unit.is_under_way and unit.order != PlayerUnit.Order.PATROL) or unit.prey != null
		or construction.job_of(unit) != null or forestry.has_job(unit)
		or forestry.has_own_area(unit)
	)


func _dismiss(group: Array[PlayerUnit]) -> void:
	construction.dismiss(group)
	forestry.dismiss(group)


## The ground at a screen position, or the site that is drawn there, or null.
func _spot_at(screen_pos: Vector2) -> Variant:
	var clicked := placer.building_at_screen(screen_pos)
	if clicked != null and BuildGrid.is_site(clicked):
		return Vector3(clicked.position.x, 0.0, clicked.position.z)
	return Terrain.pick(camera.project_ray_origin(screen_pos), camera.project_ray_normal(screen_pos))
