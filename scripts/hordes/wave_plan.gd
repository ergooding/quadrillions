## WavePlan — the waves of one run, made from a WaveSchedule when they are first asked for.
## The same schedule, seed and danger always give the same waves, so that the preview can
## show the next one.
class_name WavePlan
extends RefCounted

## More than any map has.
const ALL_SETTLEMENTS: int = 99
## How much of a wave its leaders can be, and how many of them.
const LEADERS_SHARE: float = 0.25
const MOST_LEADERS: int = 12
## Of what a wave gets on top because the player holds out, this share goes to those who lead waves,
## evenly, and the rest to those who are always there. See MissionData.presses.
const PRESSING_LEADERS: float = 0.4

## Number of waves, of which the last is the final assault. 0 goes on forever.
var count: int = 0

var _schedule: WaveSchedule = null
var _civilization: Civilization = null
## Says how many light troops come on top.
var _mode: GameMode = null
var _seed: int = 0
var _danger: float = 1.0
## From 0 to 1, how much is left of the natives.
var _strength: float = 1.0
## Every wave is what the one so many after it would have been, which can lie between two. See
## set_wait.
var _head_start: float = 0.0
## For one that grows by more and more, see MissionData.presses, and how many settlements are gone.
var _mission: MissionData = null
var _beaten: int = 0
var _waves: Dictionary = {}   # index -> WaveData
var _assault_at: int = -1


static func create(
		schedule: WaveSchedule, civilization: Civilization, run_seed: int, danger: float,
		mission: MissionData) -> WavePlan:
	var result := WavePlan.new()
	result._schedule = schedule
	result._civilization = civilization
	result._seed = run_seed
	result._danger = danger
	result._mission = mission
	result._mode = mission.mode
	result.count = mission.wave_count()
	result._assault_at = result.count - 1
	return result


## A wave by its number, counted from 0.
func wave(index: int) -> WaveData:
	if not _waves.has(index):
		_waves[index] = _make_wave(index)
	return _waves[index]


## The share of a resource that the natives of a wave this strong give, see WaveSchedule.full_loot_to.
func loot_share(type: String, strength: float) -> float:
	var times: float = strength / _schedule.full_loot_to[type]
	return 1.0 if times <= 1.0 else pow(times, -_schedule.loot_falls)


func is_assault(index: int) -> bool:
	return index == _assault_at


## Make the waves from one on weaker, down to nothing with 0.
func set_strength(strength: float, from: int) -> void:
	_strength = strength
	for index: int in _waves.keys():
		if index >= from:
			_waves.erase(index)


## So many settlements are destroyed now, which takes the edge off the waves from one on.
func set_beaten(settlements: int, from: int) -> void:
	_beaten = settlements
	set_strength(_strength, from)


## How many times as strong a wave is because the player has held out for so long.
func pressure(index: int) -> float:
	var waves := _number_of(index) - _mission.presses_from + 1 - _mission.eased_by * _beaten
	return pow(1.0 + _mission.presses, maxi(waves, 0))


## The player took so many seconds to meet the natives. The first wave is stronger for it, and
## all others go on from there.
func set_wait(seconds: float) -> void:
	if not grows_with_wait():
		return
	_head_start = maxf(seconds - _schedule.free_wait, 0.0) / _schedule.wait_per_wave
	_waves.clear()


func grows_with_wait() -> bool:
	return _schedule.wait_per_wave > 0.0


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
	var scale := _danger * _strength * _civilization.numbers
	var stage := index + _head_start
	var strength := scale * (
		_schedule.first_strength + _schedule.more_each_wave * stage
		+ _schedule.more_squared * stage * stage
	)
	var number := _number_of(index)   # what kinds it has goes by this
	if assault:
		strength *= _schedule.assault_strength
	var result := WaveData.new()
	var left := strength

	# Leaders come on top of the plain ones, but can't make up the whole wave. The first time it is
	# only one or so. What is missing up to their share goes to those just below them in size.
	var choices: Array[WaveOption] = []
	var steady: Array[WaveOption] = []
	var steady_share := 0.0
	var unled := 0.0
	for option: WaveOption in _schedule.options:
		if option.always_share > 0.0 and number >= option.always_from:
			steady.append(option)
			steady_share += option.always_share
		if number < option.from_wave:
			continue
		if option.leads_every == 0:
			if option.weight > 0.0:
				choices.append(option)
		elif assault or number % option.leads_every == 0:
			var most := clampi(roundi(strength * LEADERS_SHARE / _worth_of(option)), 1, MOST_LEADERS)
			var led := _add(result, option, mini(most, _leaders_at(option, index)))
			left -= led
			unled += maxf(most * _worth_of(option) - led, 0.0)

	var special := strength * (1.0 - _schedule.plain_share)
	for option: WaveOption in steady:
		var share := (strength + unled / steady_share) * option.always_share
		var added := _add(result, option, maxi(roundi(share / _worth_of(option)), 1))
		left -= added
		special -= strength * option.always_share
	# The light ones stay the swarm, also where leaders take up a part.
	special = clampf(special, 0.0, maxf(left, 0.0) * (1.0 - _schedule.plain_share))
	var kinds := mini(rng.randi_range(1, _schedule.most_kinds), choices.size())
	if assault:
		kinds = choices.size()
	for i: int in range(kinds):
		var option := _pick(choices, rng)
		choices.erase(option)
		left -= _add(result, option, roundi(special / kinds / _worth_of(option)))
	var more := mini(
		_mode.more_light_troops + _mode.more_light_each_wave * index, _mode.most_light_troops)
	_add(result, _schedule.plain,
		maxi(roundi(left / _worth_of(_schedule.plain)), 1) + roundi(more * scale))

	_press(result, strength * (pressure(index) - 1.0), steady)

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


## Put on top what comes because the player holds out. Never light troops, so that it wears down walls
## and doesn't only make the wave longer.
func _press(result: WaveData, pressing: float, steady: Array[WaveOption]) -> void:
	if pressing <= 0.0:
		return
	var leaders := _schedule.options.filter(
		func(option: WaveOption) -> bool: return option.leads_every > 0)
	for option: WaveOption in leaders:
		_add(result, option, floori(
			pressing * PRESSING_LEADERS / leaders.size() / _worth_of(option)))
	var shares := 0.0
	for option: WaveOption in steady:
		shares += option.always_share
	for option: WaveOption in steady:
		_add(result, option, roundi(
			pressing * (1.0 - PRESSING_LEADERS) * option.always_share / shares / _worth_of(option)))


## Which wave it would have been without a head start, counted from 1.
func _number_of(index: int) -> int:
	return floori(index + _head_start) + 1


## How many lead a wave at most: a few more each time that they came before in this run, however
## late in the schedule the run began. The final assault brings twice as many.
func _leaders_at(option: WaveOption, index: int) -> int:
	var before := 0
	for i: int in range(index):
		if _number_of(i) >= option.from_wave and _number_of(i) % option.leads_every == 0:
			before += 1
	var result := option.first_leaders + option.more_leaders * before
	return result * 2 if is_assault(index) else result


## How much strength one of a role takes up.
func _worth_of(option: WaveOption) -> float:
	return maxf(_civilization.who(option.role).worth, 0.001) * option.counts_as


## Returns the strength that was added.
func _add(result: WaveData, option: WaveOption, how_many: int) -> float:
	if how_many <= 0:
		return 0.0
	var who := _civilization.who(option.role)
	for other: WaveEntry in result.entries:
		if other.enemy == who:
			other.count += how_many
			return how_many * _worth_of(option)
	var entry := WaveEntry.new()
	entry.enemy = who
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
	return {
		"strength": _strength, "beaten": _beaten, "head_start": _head_start, "assault_at": _assault_at,
		"waves": waves,
	}


func restore(saved: Dictionary) -> void:
	_strength = saved["strength"]
	_beaten = saved.get("beaten", 0)
	_head_start = saved.get("head_start", 0.0)
	_assault_at = saved["assault_at"]
	_waves.clear()
	for index: int in saved["waves"]:
		_waves[index] = WaveData.restored(saved["waves"][index])
