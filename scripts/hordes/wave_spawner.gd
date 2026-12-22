## WaveSpawner — drives the M0 hardcoded wave schedule.
## Owned and added to the scene tree by HordeManager.
## Emits signals that HordeManager (and via it, main.gd/HUD) can react to.
class_name WaveSpawner
extends Node

## Fires when a new wave begins. index is 0-based; size is total unit count.
signal wave_started(index: int, size: int)
## Fires once all waves have been dispatched and the final trickle is complete.
signal all_waves_completed
## Fires for each individual unit that should be spawned (used by HordeManager).
signal spawn_unit(position: Vector3)

# ---------------------------------------------------------------------------
# Wave schedule (M0 hardcoded)
# ---------------------------------------------------------------------------
## Seconds after game-start before wave 0 begins.
const FIRST_WAVE_DELAY: float = 20.0
## Seconds between wave ends and the next wave beginning.
const BETWEEN_WAVE_INTERVAL: float = 45.0
## Extra gap before the final big wave (60s warning).
const FINAL_WAVE_WARNING_GAP: float = 60.0
## Units per second during trickle spawn.
const SPAWN_RATE: float = 3.5   # ~3-4 per second

## Wave sizes: indices 0-3 normal, index 4 = final big wave.
const WAVE_SIZES: Array[int] = [8, 15, 25, 40, 100]

## Spawn area center in grid cells. x=32, y=2 = north map edge.
const SPAWN_CELL: Vector2i = Vector2i(32, 2)
## Half-width of random spread around spawn center (in world units).
const SPAWN_SPREAD: float = 6.0

# ---------------------------------------------------------------------------
# Runtime state
# ---------------------------------------------------------------------------
var _wave_index: int = 0
var _units_remaining_to_spawn: int = 0
var _spawn_accumulator: float = 0.0
var _state: int = 0   # 0=waiting_first, 1=between_waves, 2=spawning, 3=done

var _timer: float = 0.0


func _ready() -> void:
	_timer = FIRST_WAVE_DELAY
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
	var size: int = WAVE_SIZES[index]
	_units_remaining_to_spawn = size
	_spawn_accumulator = 0.0
	_state = 2
	wave_started.emit(index, size)


func _tick_spawn(delta: float) -> void:
	_spawn_accumulator += delta * SPAWN_RATE
	while _spawn_accumulator >= 1.0 and _units_remaining_to_spawn > 0:
		_spawn_accumulator -= 1.0
		_units_remaining_to_spawn -= 1
		spawn_unit.emit(_random_spawn_position())

	if _units_remaining_to_spawn <= 0:
		_advance_to_next_wave()


func _advance_to_next_wave() -> void:
	var next_index: int = _wave_index + 1
	if next_index >= WAVE_SIZES.size():
		# All waves dispatched.
		_state = 3
		all_waves_completed.emit()
		return

	_wave_index = next_index
	# The final wave (index 4) gets the extra warning gap.
	var is_final: bool = (next_index == WAVE_SIZES.size() - 1)
	_timer = BETWEEN_WAVE_INTERVAL + (FINAL_WAVE_WARNING_GAP if is_final else 0.0)
	_state = 1


# ---------------------------------------------------------------------------
# Public accessors (used by HUD wave label)
# ---------------------------------------------------------------------------

## Seconds until the next wave begins. Returns -1.0 when actively spawning or done.
func time_to_next_wave() -> float:
	if _state == 0 or _state == 1:
		return _timer
	return -1.0


## Zero-based index of the current or most-recently-started wave.
func current_wave_index() -> int:
	return _wave_index


## True after all waves have been dispatched (state == 3).
func is_done() -> bool:
	return _state == 3


## Returns the current wave size for "X zombies incoming" display.
## Returns 0 when not actively spawning.
func current_wave_size() -> int:
	if _state == 2 and _wave_index < WAVE_SIZES.size():
		return WAVE_SIZES[_wave_index]
	return 0


## Returns a random world-space spawn position near the spawn cell.
func _random_spawn_position() -> Vector3:
	# Convert spawn cell to world center (cell size = 1.0).
	var cx: float = float(SPAWN_CELL.x) + 0.5
	var cz: float = float(SPAWN_CELL.y) + 0.5
	var rx: float = cx + randf_range(-SPAWN_SPREAD, SPAWN_SPREAD)
	var rz: float = cz + randf_range(-1.5, 1.5)
	return Vector3(rx, 0.0, rz)
