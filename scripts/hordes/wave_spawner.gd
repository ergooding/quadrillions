## WaveSpawner — runs the waves of a WavePlan.
## Owned and added to the scene tree by HordeManager.
## Emits signals that HordeManager (and via it, main.gd/HUD) can react to.
class_name WaveSpawner
extends Node

## Fires when a new wave begins. index is 0-based; size is total unit count.
signal wave_started(index: int, size: int)
## Fires once all waves have been dispatched and the final trickle is complete.
signal all_waves_completed
## Fires for each individual unit that should be spawned (used by HordeManager).
signal spawn_unit(data: EnemyData, position: Vector3)

## The waves to run. Must be set before this node is added to the tree.
var plan: WavePlan = null
## Has the settlements. Must be set as well.
var map: MapData = null
var native_buildings: NativeBuildings = null
## Set by HordeManager: returns whether another enemy fits on the map. The rest of a wave waits.
var has_room: Callable = Callable()
## Turn this off to hold the waves back. The time until the next one stops too.
var enabled: bool = true
## True until the player has met the natives, if the mode of the run says that they wait for
## that. The time until the first wave stands still. See make_contact.
var waits_for_contact: bool = false

# ---------------------------------------------------------------------------
# Runtime state
# ---------------------------------------------------------------------------
var _wave_index: int = 0
## Units of the current wave still to spawn, in spawn order.
var _to_spawn: Array[EnemyData] = []
var _spawn_accumulator: float = 0.0
## The settlements in the order in which waves come from them: whoever was met first, and then
## the nearest first. Empty for only the nearest first.
var _met: Array[Settlement] = []
var _state: int = 0   # 0=waiting_first, 1=between_waves, 2=spawning, 3=done

var _timer: float = 0.0


func _ready() -> void:
	_timer = plan.wave(0).delay_before
	_state = 0   # waiting for first wave
	native_buildings.destroyed.connect(_on_building_destroyed)


func _process(delta: float) -> void:
	if not enabled or waits_for_contact:
		return
	match _state:
		0:  # Waiting for first wave
			_timer -= delta
			if _timer <= 0.0:
				_begin_wave(_wave_index)
		1:  # Between waves — waiting for next wave
			_timer -= delta
			if _timer <= 0.0:
				_begin_wave(_wave_index)
		2:  # Actively spawning units via trickle
			_tick_spawn(delta)
		3:
			pass  # All done, nothing to do


func _begin_wave(index: int) -> void:
	if are_natives_beaten():
		_state = 3
		all_waves_completed.emit()
		return
	_wave_index = index
	_to_spawn.clear()
	for entry: WaveEntry in plan.wave(index).entries:
		for i: int in range(entry.count):
			_to_spawn.append(entry.enemy)
	_to_spawn.shuffle()
	_spawn_accumulator = 0.0
	_state = 2
	wave_started.emit(index, _to_spawn.size())


func _tick_spawn(delta: float) -> void:
	_spawn_accumulator += delta * current_wave().spawn_rate
	var sources := senders_of(current_wave())
	if sources.is_empty():
		_to_spawn.clear()
	if not has_room.call():
		_spawn_accumulator = minf(_spawn_accumulator, 1.0)
	while _spawn_accumulator >= 1.0 and not _to_spawn.is_empty() and has_room.call():
		_spawn_accumulator -= 1.0
		spawn_unit.emit(_to_spawn.pop_back(), sources.pick_random().way_out(randf()))

	if _to_spawn.is_empty():
		_advance_to_next_wave()


func _advance_to_next_wave() -> void:
	var next_index: int = _wave_index + 1
	if wave_count() > 0 and next_index >= wave_count():
		# All waves dispatched.
		_state = 3
		all_waves_completed.emit()
		return

	_wave_index = next_index
	_timer = plan.wave(next_index).delay_before
	_state = 1


# ---------------------------------------------------------------------------
# Public accessors (used by HUD wave label)
# ---------------------------------------------------------------------------

## Number of waves in the run, or 0 if they go on.
func wave_count() -> int:
	return plan.count


## The current or next wave.
func current_wave() -> WaveData:
	return plan.wave(_wave_index)


## True if that is the final assault.
func is_assault() -> bool:
	return plan.is_assault(_wave_index)


## Make the next wave the final assault, which comes within so many seconds.
func call_assault(within: float) -> void:
	if _state == 3:
		return
	make_contact(null)   # they all know now
	if _state == 2:
		plan.call_assault(_wave_index + 1)
		return
	plan.call_assault(_wave_index)
	_timer = minf(_timer, within)


## How much of a wave comes from where, as FlowField wants it. See EnemyData.room_taken.
func crowds_of(wave: WaveData) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var sources := senders_of(wave)
	for sender: NativeBuilding in sources:
		result.append({
			"at": sender.position,
			"count": wave.room_taken() / sources.size(),
		})
	return result


## Seconds until the next wave begins. Returns -1.0 when actively spawning or done.
## While the natives wait for contact it stands still.
func time_to_next_wave() -> float:
	if _state == 0 or _state == 1:
		return _timer
	return -1.0


## Zero-based index of the current or most-recently-started wave.
func current_wave_index() -> int:
	return _wave_index


## The buildings that the current or next wave sets out from.
func current_senders() -> Array[NativeBuilding]:
	return senders_of(current_wave())


## The enemy types in the current or next wave.
func current_enemy_types() -> Array[EnemyData]:
	return current_wave().enemy_types()


## The buildings that a wave sets out from: all that stand in as many settlements as the wave
## says. Settlements that can't send anybody any more don't count.
func senders_of(wave: WaveData) -> Array[NativeBuilding]:
	var result: Array[NativeBuilding] = []
	var settlements := _met.duplicate()
	for settlement: Settlement in map.settlements:
		if settlement not in settlements:
			settlements.append(settlement)
	var left := wave.settlements
	for settlement: Settlement in settlements:
		var senders := settlement.senders()
		if senders.is_empty():
			continue
		result.append_array(senders)
		left -= 1
		if left == 0:
			break
	return result


## True once nothing stands that natives could set out from.
func are_natives_beaten() -> bool:
	return native_buildings.sender_count() == 0


## The player has met the natives of a settlement, or with null all of them. From now on the
## time until the first wave runs, and it comes from there.
func make_contact(settlement: Settlement) -> void:
	if settlement != null and _met.is_empty():
		_met = [settlement]
	waits_for_contact = false


## With fewer buildings to send them, fewer natives come from the next wave on.
func _on_building_destroyed(building: NativeBuilding) -> void:
	if SendAbility.of(building.data) == null:
		return
	plan.set_strength(native_buildings.strength(), _wave_index + (1 if _state == 2 else 0))
	if are_natives_beaten() and _state != 3:
		_to_spawn.clear()
		_state = 3
		all_waves_completed.emit()


## True while enemies of a wave are still setting out.
func is_spawning() -> bool:
	return _state == 2


## True after all waves have been dispatched (state == 3).
func is_done() -> bool:
	return _state == 3


## Returns the current wave size for the HUD.
## Returns 0 when not actively spawning.
func current_wave_size() -> int:
	if _state == 2:
		return current_wave().total_count()
	return 0


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

func save() -> Dictionary:
	return {
		"wave": _wave_index,
		"to_spawn": SaveLinks.paths_of(_to_spawn),
		"due": _spawn_accumulator,
		"met": _met.map(func(settlement: Settlement) -> int:
			return map.settlements.find(settlement)),
		"state": _state,
		"time_left": _timer,
		"enabled": enabled,
		"waits_for_contact": waits_for_contact,
		"plan": plan.save(_wave_index),
	}


func restore(saved: Dictionary) -> void:
	plan.restore(saved["plan"])
	_wave_index = saved["wave"]
	_to_spawn.assign(SaveLinks.all_at(saved["to_spawn"]))
	_spawn_accumulator = saved["due"]
	_met.assign(saved["met"].map(func(i: int) -> Settlement: return map.settlements[i]))
	_state = saved["state"]
	_timer = saved["time_left"]
	enabled = saved["enabled"]
	waits_for_contact = saved["waits_for_contact"]
