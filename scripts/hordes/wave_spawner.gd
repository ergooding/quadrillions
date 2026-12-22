## WaveSpawner — runs the waves listed in a WaveSchedule resource.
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

## Half-size of the random spread around a spawn cell (in world units).
const SPAWN_SPREAD := Vector2(6.0, 1.5)

## The waves to run. Must be set before this node is added to the tree.
var schedule: WaveSchedule = null

# ---------------------------------------------------------------------------
# Runtime state
# ---------------------------------------------------------------------------
var _wave_index: int = 0
## Units of the current wave still to spawn, in spawn order.
var _to_spawn: Array[EnemyData] = []
var _spawn_accumulator: float = 0.0
var _state: int = 0   # 0=waiting_first, 1=between_waves, 2=spawning, 3=done

var _timer: float = 0.0


func _ready() -> void:
	if wave_count() == 0:
		push_warning("WaveSpawner: no waves in the schedule, nothing will spawn")
		_state = 3
		return
	_timer = schedule.waves[0].delay_before
	_state = 0   # waiting for first wave


func _process(delta: float) -> void:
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
	_wave_index = index
	_to_spawn.clear()
	for entry: WaveEntry in schedule.waves[index].entries:
		for i: int in range(entry.count):
			_to_spawn.append(entry.enemy)
	_to_spawn.shuffle()
	_spawn_accumulator = 0.0
	_state = 2
	wave_started.emit(index, _to_spawn.size())


func _tick_spawn(delta: float) -> void:
	_spawn_accumulator += delta * schedule.waves[_wave_index].spawn_rate
	while _spawn_accumulator >= 1.0 and not _to_spawn.is_empty():
		_spawn_accumulator -= 1.0
		spawn_unit.emit(_to_spawn.pop_back(), _random_spawn_position())

	if _to_spawn.is_empty():
		_advance_to_next_wave()


func _advance_to_next_wave() -> void:
	var next_index: int = _wave_index + 1
	if next_index >= wave_count():
		# All waves dispatched.
		_state = 3
		all_waves_completed.emit()
		return

	_wave_index = next_index
	_timer = schedule.waves[next_index].delay_before
	_state = 1


# ---------------------------------------------------------------------------
# Public accessors (used by HUD wave label)
# ---------------------------------------------------------------------------

## Number of waves in the run.
func wave_count() -> int:
	return schedule.waves.size() if schedule != null else 0


## Seconds until the next wave begins. Returns -1.0 when actively spawning or done.
func time_to_next_wave() -> float:
	if _state == 0 or _state == 1:
		return _timer
	return -1.0


## Zero-based index of the current or most-recently-started wave.
func current_wave_index() -> int:
	return _wave_index


## Where the current or next wave comes from.
func current_spawn_cells() -> Array[Vector2i]:
	return schedule.waves[_wave_index].spawn_cells if wave_count() > 0 else []


## True after all waves have been dispatched (state == 3).
func is_done() -> bool:
	return _state == 3


## Returns the current wave size for "X zombies incoming" display.
## Returns 0 when not actively spawning.
func current_wave_size() -> int:
	if _state == 2:
		return schedule.waves[_wave_index].total_count()
	return 0


## Returns a random world-space position near one of the wave's spawn cells.
func _random_spawn_position() -> Vector3:
	var cell: Vector2i = schedule.waves[_wave_index].spawn_cells.pick_random()
	var center: Vector3 = BuildGrid.cell_to_world_center(cell, Vector2i.ONE)
	return center + Vector3(
		randf_range(-SPAWN_SPREAD.x, SPAWN_SPREAD.x),
		0.0,
		randf_range(-SPAWN_SPREAD.y, SPAWN_SPREAD.y)
	)
