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
## Fires when a settlement that was met has had the time to warn all others, or nobody who knew
## about the player can send natives any more.
signal others_warned
## Fires when the settlement that was met first can't send anybody any more before the first
## wave, which comes so many seconds later for it.
signal first_wave_delayed(seconds: float)

## The waves to run. Must be set before this node is added to the tree.
var plan: WavePlan = null
## Has the settlements. Must be set as well.
var map: MapData = null
var native_buildings: NativeBuildings = null
## Set by HordeManager: returns whether another enemy fits on the map. The rest of a wave waits.
var has_room: Callable = Callable()
## Whether the player can have the next wave come before its time, if the mode says so.
var can_call: bool = false
## Turn this off to hold the waves back. The time until the next one stops too.
var enabled: bool = true
## True until the player has met the natives, if the mode of the run says that they wait for
## that. The time until the next wave stands still. See make_contact.
var waits_for_contact: bool = false
## Seconds that the player has taken to meet them.
var _waited: float = 0.0
## Whether waves may come from settlements that the player hasn't met.
var do_all_know: bool = true
## Seconds until they do. Runs from the first contact on. See time_to_warning.
var warning_left: float = 0.0

# ---------------------------------------------------------------------------
# Runtime state
# ---------------------------------------------------------------------------
var _wave_index: int = 0
## Units of the current wave still to spawn, in spawn order.
var _to_spawn: Array[EnemyData] = []
var _spawn_accumulator: float = 0.0
## The settlements that the player has met, in that order. Waves come from the first of them,
## and then from the nearest first.
var _met: Array[Settlement] = []
## Seconds that the wave on its way came before its time, because the player called it.
var seconds_skipped: float = 0.0
var _state: int = 0   # 0=waiting_first, 1=between_waves, 2=spawning, 3=done

var _timer: float = 0.0
## Both set by wait_for_contact.
var _warning_time: float = 0.0
var _delay_if_beaten: float = 0.0


func _ready() -> void:
	_timer = plan.wave(0).delay_before
	_state = 0   # waiting for first wave
	native_buildings.destroyed.connect(_on_building_destroyed)
	native_buildings.settlement_destroyed.connect(func(_settlement: Settlement) -> void:
		plan.set_beaten(native_buildings.settlements_destroyed(), _next_to_set_out()))


func _process(delta: float) -> void:
	if waits_for_contact:
		_waited += delta
	if not enabled or waits_for_contact:
		return
	_tick_warning(delta)
	if _state < 2 and current_senders().is_empty() and not are_natives_beaten():
		return   # those who know have nobody left to send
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


## Why the player can't call the next wave now, or "" if they can. Waves can overlap, but each
## has to have set out before the next is called.
func call_problem() -> String:
	if not can_call:
		return "Waves can't be called here."
	if not enabled:
		return "The waves are turned off."
	if is_spawning():
		return "This wave is still setting out."
	if is_done() or are_natives_beaten():
		return "No more waves are coming."
	if waits_for_contact or current_senders().is_empty():
		return "Nobody is left to send."
	return ""


## Have the next wave set out now instead of when its time comes. The time before the one after
## it runs from then on, in full.
func call_next_wave() -> void:
	if call_problem() != "":
		return
	seconds_skipped = _timer
	_timer = 0.0
	_begin_wave(_wave_index)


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


func _tick_warning(delta: float) -> void:
	if time_to_warning() < 0.0:
		return
	warning_left -= delta
	if warning_left <= 0.0:
		do_all_know = true
		others_warned.emit()


func _advance_to_next_wave() -> void:
	var next_index: int = _wave_index + 1
	if wave_count() > 0 and next_index >= wave_count():
		# All waves dispatched.
		_state = 3
		all_waves_completed.emit()
		return

	seconds_skipped = 0.0
	_wave_index = next_index
	_timer = plan.wave(next_index).delay_before
	_state = 1
	if is_assault():
		do_all_know = true   # it comes from all of them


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
## says. Settlements that can't send anybody any more don't count, nor those that don't know
## about the player.
func senders_of(wave: WaveData) -> Array[NativeBuilding]:
	var result: Array[NativeBuilding] = []
	var settlements := _met.duplicate()
	if do_all_know:
		settlements = _met.slice(0, 1)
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


## Hold the waves back until the player meets the natives. The first settlement that is met
## warns the others after so many seconds. If it is beaten before the first wave, that comes
## delay_if_beaten seconds later.
func wait_for_contact(warning_time: float, delay_if_beaten: float) -> void:
	waits_for_contact = true
	do_all_know = false
	_warning_time = warning_time
	_delay_if_beaten = delay_if_beaten
	warning_left = warning_time


## The player has met the natives of a settlement, or with null all of them. From now on the
## time until the next wave runs, and it comes from there.
func make_contact(settlement: Settlement) -> void:
	if settlement == null:
		do_all_know = true
	elif settlement not in _met:
		_met.append(settlement)
	if waits_for_contact:
		plan.set_wait(_waited)
	waits_for_contact = false


## Seconds until every settlement knows about the player, or -1.0 if there is nothing to warn
## of or nobody to be warned.
func time_to_warning() -> float:
	if do_all_know or waits_for_contact or is_done():
		return -1.0
	var is_anybody_unaware := map.settlements.any(func(settlement: Settlement) -> bool:
		return settlement not in _met and not settlement.is_destroyed)
	return warning_left if is_anybody_unaware else -1.0


## A settlement that the player has met can't send anybody any more. That only buys time: once
## none of those that knew can, all others know.
func _on_settlement_beaten(settlement: Settlement) -> void:
	if _state == 0 and settlement == _met[0] and _delay_if_beaten > 0.0:
		_timer += _delay_if_beaten
		first_wave_delayed.emit(_delay_if_beaten)
	if not do_all_know and _met.all(func(met: Settlement) -> bool: return met.senders().is_empty()):
		do_all_know = true
		others_warned.emit()


## With fewer buildings to send them, fewer natives come from the next wave on.
func _on_building_destroyed(building: NativeBuilding) -> void:
	if SendAbility.of(building.data) == null:
		return
	plan.set_strength(native_buildings.strength(), _next_to_set_out())
	if are_natives_beaten() and _state != 3:
		_to_spawn.clear()
		_state = 3
		all_waves_completed.emit()
	elif building.settlement in _met and building.settlement.senders().is_empty() and not is_done():
		_on_settlement_beaten(building.settlement)


## The first wave that can still become weaker.
func _next_to_set_out() -> int:
	return _wave_index + (1 if _state == 2 else 0)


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
		"waited": _waited,
		"do_all_know": do_all_know,
		"warning_left": warning_left,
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
	_waited = saved.get("waited", 0.0)
	# In older games everybody knew from the first contact on.
	do_all_know = saved.get("do_all_know", not waits_for_contact)
	warning_left = saved.get("warning_left", _warning_time)
