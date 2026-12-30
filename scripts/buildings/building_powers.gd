## BuildingPowers — what buildings do to everybody around them by themselves: heal their own
## side with a MendAbility, and stamp on enemies with a StompAbility. Those that walk do it on
## their way too. Created by main.gd and added as a scene child (NOT an autoload).
class_name BuildingPowers
extends Node

## Emitted when a building stamps on the ground.
signal stomped(building: Node3D, stomp: StompAbility)

# Injected by main.gd before add_child.
var horde_manager: HordeManager = null
var unit_manager: UnitManager = null

var _mend_left: Dictionary = {}    # building node -> seconds until it heals again
var _stomp_left: Dictionary = {}   # building node -> seconds until it can stamp again


func _ready() -> void:
	BuildGrid.building_registered.connect(
		func(building: Node3D, data: BuildingData, _cell: Vector2i) -> void: _set_up(building, data))
	BuildGrid.building_upgraded.connect(
		func(building: Node3D, _old: BuildingData, data: BuildingData) -> void: _set_up(building, data))
	BuildGrid.building_unregistered.connect(func(building: Node3D, _data: BuildingData) -> void:
		_mend_left.erase(building)
		_stomp_left.erase(building))


func _set_up(building: Node3D, data: BuildingData) -> void:
	_mend_left.erase(building)
	_stomp_left.erase(building)
	if MendAbility.of(data) != null:
		_mend_left[building] = MendAbility.of(data).interval
	if StompAbility.of(data) != null:
		_stomp_left[building] = 0.0


func _physics_process(delta: float) -> void:
	for building: Node3D in _mend_left:
		_mend_left[building] -= delta
		if _mend_left[building] <= 0.0:
			_mend(building)
	for building: Node3D in _stomp_left:
		_stomp_left[building] = maxf(_stomp_left[building] - delta, 0.0)
		if _stomp_left[building] == 0.0:
			_stomp(building)


func _mend(building: Node3D) -> void:
	var mend := MendAbility.of(building.get_meta("building_data"))
	_mend_left[building] = mend.interval
	for other: Node3D in BuildGrid.buildings_around(building.position, mend.radius, true):
		BuildGrid.mend_building(other, mend.amount)
	unit_manager.mend_around(building.position, mend)


func _stomp(building: Node3D) -> void:
	var stomp := StompAbility.of(building.get_meta("building_data"))
	var at := building.position
	var is_close := func(enemy: HordeUnit) -> bool:
		return enemy.flight == null and enemy.drawn_position().distance_to(at) <= stomp.radius
	if not horde_manager.index.around(at, stomp.radius).any(is_close):
		return
	_stomp_left[building] = stomp.interval
	# First, so that those it kills fly too.
	if stomp.push != null:
		horde_manager.push(at, stomp.push)
	horde_manager.blast(
		at, stomp.radius, stomp.damage * Progress.factor(StatBonus.Stat.TOWER_DAMAGE),
		stomp.types, KillCount.of_building(building))
	stomped.emit(building, stomp)


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

func save(links: SaveLinks) -> Dictionary:
	return {"mend_left": links.numbered(_mend_left), "stomp_left": links.numbered(_stomp_left)}


func restore(saved: Dictionary, links: SaveLinks) -> void:
	_mend_left = links.with_things(saved["mend_left"])
	_stomp_left = links.with_things(saved["stomp_left"])
