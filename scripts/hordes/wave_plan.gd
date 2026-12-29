## WavePlan — the waves of one run, made from a WaveSchedule when they are first asked for.
## The same schedule, seed and danger always give the same waves, so that the preview can
## show the next one.
class_name WavePlan
extends RefCounted

## More than any map has.
const ALL_SETTLEMENTS: int = 99

## Number of waves, of which the last is the final assault. 0 goes on forever, until
## something calls the assault.
var count: int = 0
## See MissionData.least_assault.
var least_assault: int = 0

var _schedule: WaveSchedule = null
var _civilization: Civilization = null
var _seed: int = 0
var _danger: float = 1.0
## From 0 to 1, how much is left of the natives.
var _strength: float = 1.0
var _waves: Dictionary = {}   # index -> WaveData
var _assault_at: int = -1


static func create(
		schedule: WaveSchedule, civilization: Civilization, run_seed: int, danger: float,
		wave_count: int) -> WavePlan:
	var result := WavePlan.new()
	result._schedule = schedule
	result._civilization = civilization
	result._seed = run_seed
	result._danger = danger
	result.count = wave_count
	result._assault_at = wave_count - 1
	return result


## A wave by its number, counted from 0.
func wave(index: int) -> WaveData:
	if not _waves.has(index):
		_waves[index] = _make_wave(index)
	return _waves[index]


func is_assault(index: int) -> bool:
	return index == _assault_at


## Turn a wave that hasn't started into the final assault. More waves follow it.
func call_assault(index: int) -> void:
	_assault_at = index
	_waves.erase(index)


## Make the waves from one on weaker, down to nothing with 0.
func set_strength(strength: float, from: int) -> void:
	_strength = strength
	for index: int in _waves.keys():
		if index >= from:
			_waves.erase(index)


## Every enemy type that can appear, also as the crew of another.
func enemy_types() -> Array[EnemyData]:
	var result: Array[EnemyData] = [_civilization.who(_schedule.plain.role)]
	for option: WaveOption in _schedule.options:
		result.append(_civilization.who(option.role))
	for data: EnemyData in result.duplicate():
		var crew := CrewAbility.of(data)
		if crew != null and crew.enemy not in result:
			result.append(crew.enemy)
	return result


func _make_wave(index: int) -> WaveData:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_seed, "wave", index])
	var assault := is_assault(index)
	if assault:
		index = maxi(index, least_assault)
	var strength := _danger * _strength * _civilization.numbers * (
		_schedule.first_strength + _schedule.more_each_wave * index
		+ _schedule.more_squared * index * index
	)
	if assault:
		strength *= _schedule.assault_strength
	var result := WaveData.new()
	var left := strength

	# Leaders come on top of the plain ones, but can't make up the whole wave.
	var choices: Array[WaveOption] = []
	for option: WaveOption in _schedule.options:
		if index + 1 < option.from_wave:
			continue
		if option.leads_every == 0:
			choices.append(option)
		elif assault or (index + 1) % option.leads_every == 0:
			var leaders := clampi(roundi(strength * 0.25 / _worth_of(option)), 1, 12)
			left -= _add(result, option, leaders)

	var special := minf(strength * (1.0 - _schedule.plain_share), maxf(left, 0.0))
	var kinds := mini(rng.randi_range(1, _schedule.most_kinds), choices.size())
	if assault:
		kinds = choices.size()
	for i: int in range(kinds):
		var option := _pick(choices, rng)
		choices.erase(option)
		left -= _add(result, option, roundi(special / kinds / _worth_of(option)))
	_add(result, _schedule.plain, maxi(roundi(left / _worth_of(_schedule.plain)), 1))

	result.spawn_rate = maxf(
		_schedule.spawn_rate, result.total_count() / _schedule.longest_spawn
	)
	result.settlements = (
		ALL_SETTLEMENTS if assault else 1 + index / maxi(_schedule.waves_per_settlement, 1)
	)
	result.delay_before = _schedule.delay
	if index == 0:
		result.delay_before = _schedule.first_delay
	elif assault:
		result.delay_before = _schedule.assault_delay
	return result


## How much strength one of a role takes up.
func _worth_of(option: WaveOption) -> float:
	return maxf(_civilization.who(option.role).worth, 0.001) * option.counts_as


## Returns the strength that was added.
func _add(result: WaveData, option: WaveOption, how_many: int) -> float:
	if how_many <= 0:
		return 0.0
	var entry := WaveEntry.new()
	entry.enemy = _civilization.who(option.role)
	entry.count = how_many
	result.entries.append(entry)
	return how_many * _worth_of(option)


static func _pick(choices: Array[WaveOption], rng: RandomNumberGenerator) -> WaveOption:
	var total := 0.0
	for option: WaveOption in choices:
		total += option.weight
	var roll := rng.randf() * total
	for option: WaveOption in choices:
		roll -= option.weight
		if roll < 0.0:
			return option
	return choices.back()


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

## With the waves that have been made from one on, because they were made for what the natives
## had left then.
func save(from: int) -> Dictionary:
	var waves: Dictionary = {}
	for index: int in _waves:
		if index >= from:
			waves[index] = (_waves[index] as WaveData).save()
	return {"strength": _strength, "assault_at": _assault_at, "waves": waves}


func restore(saved: Dictionary) -> void:
	_strength = saved["strength"]
	_assault_at = saved["assault_at"]
	_waves.clear()
	for index: int in saved["waves"]:
		_waves[index] = WaveData.restored(saved["waves"][index])
