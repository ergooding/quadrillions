## UnitOrders — turns buttons, keys and clicks into orders for the selected units.
## Created by main.gd and added as a scene child (NOT an autoload).
##
## Attack, Move and Patrol first wait for a click on the map or the minimap. With Shift held,
## an order comes after those a unit already has. UnitManager carries the orders out.
## Buildings that can walk and are selected with units get the same orders, as far as they can
## follow them; see walkers_for.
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

const NOWHERE: Vector2i = Vector2i(-1, -1)

## Saved games keep these numbers, so a new one goes to the end. BUILDING_SPOT is for buildings: the
## click says where to gather or walk.
enum Command { NONE, ATTACK, MOVE, STOP, HOLD, PATROL, TURN, DIG_IN, BUILDING_SPOT, SHIELD_WALL }


## An order that one unit carries out now or later.
class Order:
	var command: Command
	var at: Vector3
	## What to attack, or null.
	var enemy: HordeUnit
	## The speed of the slowest of those who got it together.
	var pace: float = INF
	## What ground all of them can cross.
	var together: Travel = null
	## How they arrange themselves there, and on the way.
	var formation: Formation = null
	## Where everybody goes to dig in, or null.
	var plan: DigInPlan = null

	func _init(p_command: Command, p_at: Vector3, p_enemy: HordeUnit) -> void:
		command = p_command
		at = p_at
		enemy = p_enemy

	## False if it is to attack somebody who is dead already. Then it comes to nothing.
	func is_open(links: SaveLinks) -> bool:
		return enemy == null or links.number_of(enemy) != SaveLinks.NONE

	func save(unit: PlayerUnit, links: SaveLinks) -> Dictionary:
		return {
			"command": command, "at": at, "enemy": links.number_of(enemy),
			"pace": pace, "together": Travel.save_together(together),
			"formation": formation.save_for(unit, links),
			"plan": plan.save_for(unit, links) if plan != null else {},
		}

	static func restored(unit: PlayerUnit, saved: Dictionary, links: SaveLinks) -> Order:
		var result := Order.new(
			saved["command"], saved["at"], links.native(saved["enemy"]))
		result.pace = saved["pace"]
		result.together = Travel.restore_together(saved["together"])
		result.formation = Formation.restored_for(unit, saved["formation"], links)
		if not saved["plan"].is_empty():
			result.plan = DigInPlan.restored_for(unit, saved["plan"], links)
		return result


# Injected by main.gd before add_child.
var camera: Camera3D = null
var placer: BuildingPlacer = null
var selection: Selection = null
var unit_manager: UnitManager = null
var construction: Construction = null
var forestry: Forestry = null
var gathering: Gathering = null
var walking_buildings: WalkingBuildings = null

## The order that waits for a click.
var _aiming: Command = Command.NONE
## The cell that Dig in was last tried at.
var _tried_at: Vector2i = NOWHERE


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
	_try_dig_in()
	for unit: PlayerUnit in unit_manager.units:
		if not unit.queued.is_empty() and unit.is_alive() and not _is_busy(unit):
			# Carrying out an order drops the ones after it, so hold on to them.
			var later := unit.queued
			var next: Order = later.pop_front()
			_carry_out(unit, next)
			unit.queued = later


## While Dig in waits for its click, show what a click would do.
func _try_dig_in() -> void:
	if not is_aiming(Command.DIG_IN) or get_viewport().gui_get_hovered_control() != null:
		return
	var at: Variant = _spot_at(get_viewport().get_mouse_position())
	if at == null:
		return
	var cell := BuildGrid.world_to_cell(at)
	if cell != _tried_at:
		_tried_at = cell
		unit_manager.show_trial(unit_manager.plan_dig_in(able_to(Command.DIG_IN), at))


## True while an order waits for a click: a certain one, or any.
func is_aiming(command: Command = Command.NONE) -> bool:
	return _aiming != Command.NONE and (command == Command.NONE or command == _aiming)


func stop_aiming() -> void:
	if not is_aiming():
		return
	_aiming = Command.NONE
	_tried_at = NOWHERE
	unit_manager.show_trial(null)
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
				return unit.block != null and not unit.block.is_square and unit.camp == null
			Command.DIG_IN:
				return unit.dig_in != null and unit.mover.can_move()
			Command.SHIELD_WALL:
				return unit.wall != null and unit.camp == null
		return true)


## The selected buildings that can follow an order. They close the way where they stand, so they
## don't patrol, and they have no place in a ring that is dug in.
func walkers_for(command: Command) -> Array[Node3D]:
	match command:
		Command.MOVE, Command.STOP, Command.HOLD:
			return selection.walkers()
		Command.ATTACK:
			return selection.walkers().filter(func(building: Node3D) -> bool:
				return Improvements.attack_of(building) != null)
	return []


## True if anybody selected can follow an order.
func can_follow(command: Command) -> bool:
	return not able_to(command).is_empty() or not walkers_for(command).is_empty()


## Give the selected units an order, or wait for a click if it needs one. Returns false
## if none of them can follow it.
func give(command: Command) -> bool:
	stop_aiming()
	var group := able_to(command)
	if not can_follow(command):
		var reason := "They can't move."
		if command == Command.ATTACK:
			reason = "They can't fight."
		elif command == Command.TURN:
			reason = "They don't stand in a line."
		elif command == Command.DIG_IN:
			reason = "They can't dig in."
		elif command == Command.SHIELD_WALL:
			reason = "They have no shields to form a wall with."
		refused.emit(reason)
		return false
	if command == Command.DIG_IN and not group.any(
		func(unit: PlayerUnit) -> bool: return unit.block != null
	):
		refused.emit("Digging in takes a squad that can close the way.")
		return false
	match command:
		Command.TURN:
			_dismiss(group)
			unit_manager.order_turn(group)
		Command.SHIELD_WALL:
			unit_manager.order_shield_wall(
				group, not group.all(func(unit: PlayerUnit) -> bool: return unit.is_walled))
		Command.STOP:
			_dismiss(group)
			unit_manager.order_stop(group)
			walking_buildings.stop(walkers_for(command))
		Command.HOLD:
			_dismiss(group)
			unit_manager.order_hold(group)
			walking_buildings.stop(walkers_for(command))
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
	if enemy != null and can_follow(Command.ATTACK):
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
	var walkers := walkers_for(command)
	if group.is_empty() and walkers.is_empty():
		refused.emit("They can't fight." if command == Command.ATTACK else "They can't move.")
		return
	if command == Command.ATTACK and enemy == null:
		group.append_array(_followers())
	var plan: DigInPlan = null
	if command == Command.DIG_IN:
		plan = unit_manager.plan_dig_in(group, at)
		if plan == null:
			refused.emit("There is no room to dig in.")
			return
	var pace := walking_buildings.speed_of(walkers)
	for unit: PlayerUnit in group:
		pace = minf(pace, unit.mover.own_speed())
	var together := _travel_of(group, walkers) if enemy == null else null
	var works: Dictionary = {}   # spot -> true
	var is_all_work := true
	if command == Command.MOVE or (command == Command.ATTACK and enemy == null):
		var leaving := group.filter(func(unit: PlayerUnit) -> bool:
			return not (_is_queueing() and _is_busy(unit)))
		unit_manager.make_room_for(leaving)
	var front := _front_of(command, group, at)
	var middle := Shelter.snap(at)
	var formation := Formation.new(group, middle, front)
	formation.march.together = together
	for unit: PlayerUnit in formation.order:
		var order := Order.new(command, at, enemy)
		order.formation = formation
		order.pace = pace
		order.together = together
		order.plan = plan
		if _is_queueing() and _is_busy(unit):
			unit.queued.append(order)
			is_all_work = false
			continue
		var work: Variant = _carry_out(unit, order)
		if work != null:
			works[work] = true
		else:
			is_all_work = false
	if not walkers.is_empty():
		is_all_work = false
		var spot := middle
		if enemy == null and not group.is_empty():
			spot = formation.spot_behind(middle, front, walking_buildings.depth_of(walkers))
		var refusal := walking_buildings.order_all(
			walkers, spot, pace, command == Command.ATTACK, _is_queueing(), formation.march)
		if refusal != "":
			refused.emit(refusal)
	for work: Vector3 in works:
		selection.show_order(work, Selection.RANGE_COLOR)
	if not is_all_work:
		selection.show_order(
			at, Selection.ENEMY_COLOR if command == Command.ATTACK else Selection.OWN_COLOR)


## Who goes along behind when the others go to fight: those that can't fight themselves, but
## have no other work either.
func _followers() -> Array[PlayerUnit]:
	return selection.own_units.filter(func(unit: PlayerUnit) -> bool:
		return (
			unit.weapon == null and unit.mover.can_move() and BuildAbility.of(unit.data) == null
			and FellAbility.of(unit.data) == null and GatherAbility.of(unit.data) == null))


## Where a group that is sent somewhere is to look: ahead if it goes to fight, or else to where
## the natives come from.
func _front_of(command: Command, group: Array[PlayerUnit], at: Vector3) -> Vector3:
	var natives_go := unit_manager.horde_manager.way_at(at)
	if command == Command.MOVE and natives_go != Vector2.ZERO:
		return -Vector3(natives_go.x, 0.0, natives_go.y).normalized()
	var middle := Vector3.ZERO
	for unit: PlayerUnit in group:
		middle += unit.position / group.size()
	return Vector3.BACK if middle.distance_to(at) < 0.5 else middle.direction_to(at)


## What ground everybody of a group can cross, or null if they all travel alike.
func _travel_of(group: Array[PlayerUnit], walkers: Array[Node3D]) -> Travel:
	var kinds: Array[Travel] = []
	for building: Node3D in walkers:
		var travel := walking_buildings.travel_of(building)
		if travel not in kinds:
			kinds.append(travel)
	for unit: PlayerUnit in group:
		if unit.travel != null and unit.travel not in kinds:
			kinds.append(unit.travel)
	return Travel.together(kinds) if kinds.size() > 1 else null


## Returns where the unit goes to work, or null if it doesn't. Workers, woodcutters
## and gatherers take the closest work to where they are sent.
func _carry_out(unit: PlayerUnit, order: Order) -> Variant:
	var alone: Array[PlayerUnit] = [unit]
	if order.enemy != null and order.enemy.state == HordeUnit.State.DEAD:
		return null
	_dismiss(alone)
	if order.plan != null:
		unit_manager.order_dig_in(unit, order.plan)
		unit.mover.pace = order.pace
		unit.together = order.together
		unit.march = order.formation.march
		return null
	var spot := order.formation.spot_of(unit)
	var front := order.formation.front
	match order.command:
		Command.ATTACK:
			if order.enemy != null:
				unit_manager.order_attack(alone, order.enemy)
			else:
				unit_manager.order_move(alone, spot, true, front)
			unit.mover.pace = order.pace
			unit.together = order.together
		Command.PATROL:
			unit_manager.order_patrol(alone, spot)
			unit.mover.pace = order.pace
			unit.together = order.together
		Command.MOVE:
			unit_manager.order_move(alone, spot, false, front)
			unit.mover.pace = order.pace
			unit.together = order.together
			if BuildAbility.of(unit.data) != null:
				_repair_at(order.at)
				var site := construction.order(alone, order.at)
				if site != null:
					return site.position
			elif FellAbility.of(unit.data) != null and forestry.order(alone, order.at):
				return order.at
			elif GatherAbility.of(unit.data) != null and gathering.order(alone, order.at):
				return order.at
	unit.march = order.formation.march
	return null


## Workers sent to a damaged building repair it.
func _repair_at(at: Vector3) -> void:
	var building := BuildGrid.nearest_building(at, 0.5)
	if building != null and construction.repairs.is_damaged(building):
		construction.repairs.start(building)


## True until a unit has done what it was told last. A patrol never ends by itself, so the
## next order ends it.
func _is_busy(unit: PlayerUnit) -> bool:
	return (
		(unit.is_under_way and unit.order != PlayerUnit.Order.PATROL) or unit.prey != null
		or (unit.camp != null and not unit.is_dug_in())
		or construction.job_of(unit) != null or forestry.has_job(unit)
		or forestry.has_own_area(unit)
	)


func _dismiss(group: Array[PlayerUnit]) -> void:
	construction.dismiss(group)
	forestry.dismiss(group)
	gathering.dismiss(group)


## The ground at a screen position, or the site that is drawn there, or null. For workers also
## the damaged building there.
func _spot_at(screen_pos: Vector2) -> Variant:
	var clicked := placer.building_at_screen(screen_pos)
	var is_for_workers := selection.own_units.any(func(unit: PlayerUnit) -> bool:
		return BuildAbility.of(unit.data) != null)
	if clicked != null and (
		BuildGrid.is_site(clicked)
		or (is_for_workers and construction.repairs.is_damaged(clicked))
	):
		return Vector3(clicked.position.x, 0.0, clicked.position.z)
	screen_pos = TubeGlass.to_picture(screen_pos)
	return Terrain.pick(camera.project_ray_origin(screen_pos), camera.project_ray_normal(screen_pos))
