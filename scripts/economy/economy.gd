## Economy — autoload singleton.
## Tracks the single Supply resource and emits supply_changed whenever it updates.
## Gatherer buildings register/unregister themselves to drive passive income.
extends Node

## Emitted whenever supply changes. Carries (new_amount: int).
signal supply_changed(new_amount: int)

const STARTING_SUPPLY: int = 20

var supply: int = STARTING_SUPPLY

# Tracks active gatherer timers keyed by building node path.
var _gatherer_timers: Dictionary = {}


func _ready() -> void:
	supply_changed.emit(supply)
	# Clean up gatherer timers when a building is destroyed by the horde.
	BuildGrid.building_destroyed.connect(_on_building_destroyed)


func _on_building_destroyed(building_node: Node3D, _data: BuildingData) -> void:
	unregister_gatherer(building_node)


## Attempt to spend amount. Returns true and deducts if affordable.
func try_spend(amount: int) -> bool:
	if supply >= amount:
		supply -= amount
		supply_changed.emit(supply)
		return true
	return false


## Add supply (refund, income, etc.).
func add_supply(amount: int) -> void:
	supply += amount
	supply_changed.emit(supply)


## Register a gatherer building so it generates passive income.
## building_node: the Node3D representing the placed building.
## data: BuildingData resource.
func register_gatherer(building_node: Node, data: Resource) -> void:
	if _gatherer_timers.has(building_node):
		return
	var timer := Timer.new()
	timer.wait_time = data.supply_tick_interval
	timer.autostart = true
	timer.timeout.connect(_on_gatherer_tick.bind(data.supply_per_tick))
	add_child(timer)
	_gatherer_timers[building_node] = timer


## Unregister a gatherer building (on removal).
func unregister_gatherer(building_node: Node) -> void:
	if _gatherer_timers.has(building_node):
		var timer: Timer = _gatherer_timers[building_node]
		timer.stop()
		timer.queue_free()
		_gatherer_timers.erase(building_node)


func _on_gatherer_tick(amount: int) -> void:
	add_supply(amount)


## Reset all state for scene reload. Called by GameOverScreen before
## get_tree().reload_current_scene(). Stops and frees all gatherer timers,
## then restores supply to STARTING_SUPPLY.
func reset() -> void:
	# Stop and free every active gatherer timer.
	for key: Variant in _gatherer_timers:
		var timer: Timer = _gatherer_timers[key]
		if is_instance_valid(timer):
			timer.stop()
			timer.queue_free()
	_gatherer_timers.clear()
	# Restore starting supply and notify listeners.
	supply = STARTING_SUPPLY
	supply_changed.emit(supply)
