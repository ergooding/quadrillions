## SoundVoices — plays what is heard once: shots, blows, deaths. There can be hundreds in a second,
## so what happens at the same moment in the same place is one sound, and only so many are heard
## together. The loudest and most important go first. BattleSound owns it.
class_name SoundVoices
extends RefCounted

## Seconds that something waits for others of its kind to happen with it.
const GATHERING: float = 0.06
## How large a place is, in cells.
const PLACE: float = 6.0
## So many begin at most each time.
const MOST_NEW: int = 6
## Shots on their way at most. With so many, nobody misses one.
const MOST_LATER: int = 200
## What a full weight is worth against loudness, in decibels.
const WEIGHT_WORTH: float = 24.0
## A blow of whoever is selected comes before others by so many decibels.
const OWN_FIRST: float = 20.0
## A sound that is on loses this many decibels of its rank per second, to make way for new ones.
const AGING: float = 25.0
## A new one must be so much better than the one whose place it takes.
const BETTER: float = 3.0


## All of a kind that happen at one place.
class Happening:
	var kind: SoundKind
	var key: Variant   # what it is counted with
	var bus: StringName
	var count: float = 0.0
	var sum: Vector3 = Vector3.ZERO
	var times: int = 0
	var is_selected: bool = false
	var at: Vector3
	var in_feed: bool = false
	var rank: float = 0.0
	var loudness: float = 0.0
	var is_many: bool = false


class Voice:
	var player: AudioStreamPlayer3D
	var kind: SoundKind = null
	var rank: float = 0.0
	var in_feed: bool = false


var recipe: SoundRecipe = null
var ear: SoundEar = null
var vision: Vision = null

var _voices: Array[Voice] = []
# Of these there are two: for others, and for those who are selected, who stay apart from them.
var _waiting: Array[Dictionary] = [{}, {}]   # kind -> place -> Happening
var _left: float = GATHERING
var _later: Array = []   # [seconds left, kind, where]
var _pace: Array[Dictionary] = [{}, {}]    # key of a Happening -> how many there were in about the last second
var _rests: Array[Dictionary] = [{}, {}]   # key -> seconds until many of it may be heard again


func fill(mixer: SoundMixer) -> void:
	for i: int in range(recipe.voices_near + recipe.feed_voices):
		var voice := Voice.new()
		voice.player = mixer.make_player(SoundMixer.VOICES)
		_voices.append(voice)


## Something happens at a spot. count is how many of the usual it is worth. Call it as often as it
## happens: this only writes it down. is_selected is for what somebody selected does: the direct
## feed has it, however far from the one that leads, and their blows are up front.
func hear(kind: SoundKind, at: Vector3, count: float = 1.0, is_selected: bool = false) -> void:
	if kind == null:
		return
	var waiting := _waiting[int(is_selected)]
	var places: Dictionary = waiting.get(kind, {})
	if places.is_empty():
		waiting[kind] = places
	var place := Vector2i(int(at.x / PLACE), int(at.z / PLACE))
	var happening: Happening = places.get(place)
	if happening == null:
		happening = Happening.new()
		happening.kind = kind
		happening.is_selected = is_selected
		places[place] = happening
	happening.count += count
	happening.sum += at
	happening.times += 1


## The same for something that takes some seconds to get there, such as a bullet.
func hear_later(kind: SoundKind, at: Vector3, after: float) -> void:
	if after < GATHERING:
		hear(kind, at)
	elif _later.size() < MOST_LATER:
		_later.append([after, kind, at])


func update(delta: float) -> void:
	for entry: Array in _later:
		entry[0] -= delta
		if entry[0] <= 0.0:
			hear(entry[1], entry[2])
	_later = _later.filter(func(entry: Array) -> bool: return entry[0] > 0.0)
	for voice: Voice in _voices:
		voice.rank -= AGING * delta
	for whose: int in range(2):
		for key: Variant in _pace[whose]:
			_pace[whose][key] *= exp(-delta)
			_rests[whose][key] = maxf(_rests[whose].get(key, 0.0) - delta, 0.0)
	_left -= delta
	if _left > 0.0:
		return
	_left = GATHERING
	var heard: Array[Happening] = []
	for whose: int in range(2):
		for kind: SoundKind in _waiting[whose]:
			var groups := _by_depth(kind, _waiting[whose][kind].values())
			for key: Variant in groups:
				_look_at(kind, key, groups[key], _pace[whose], _rests[whose], heard)
		_waiting[whose] = {}
	if heard.is_empty():
		return
	heard.sort_custom(func(a: Happening, b: Happening) -> bool: return a.rank > b.rank)
	for happening: Happening in heard.slice(0, MOST_NEW):
		var voice := _place_for(happening)
		if voice != null:
			_play(voice, happening)
			if happening.is_many:
				_rests[int(happening.is_selected)][happening.key] = (
					happening.kind.many_rest * randf_range(0.5, 1.5))


## Work out where each is, and what is counted together: all of a kind, or if it has a version for
## afar, what comes through the same bus. Returns key -> happenings.
func _by_depth(kind: SoundKind, happenings: Array) -> Dictionary:
	var groups: Dictionary = {}
	for what: Happening in happenings:
		what.at = what.sum / what.times
		what.in_feed = ear.subject != null and (what.is_selected or ear.is_in_feed(what.at))
		what.bus = ear.place(what.at) if what.in_feed else SoundMixer.VOICES
		what.key = kind if kind.afar.is_empty() else [kind, what.bus]
		if not groups.has(what.key):
			groups[what.key] = []
		groups[what.key].append(what)
	return groups


## Add to heard what can be heard of one kind.
func _look_at(
		kind: SoundKind, key: Variant, happenings: Array, pace: Dictionary, rests: Dictionary,
		heard: Array[Happening]) -> void:
	# What is close by is heard one by one, however many there are.
	var is_apart: bool = not kind.afar.is_empty() and happenings[0].bus in [
		SoundMixer.DIRECT, SoundMixer.MIDDLE]
	if kind.many_pace > 0.0 and not kind.many.is_empty() and not is_apart:
		pace[key] = happenings.reduce(
			func(sum: float, happening: Happening) -> float: return sum + happening.count,
			pace.get(key, 0.0))
		if pace[key] >= kind.many_pace:
			if rests.get(key, 0.0) > 0.0:
				return   # part of the many that are on
			for happening: Happening in happenings:
				happening.is_many = true
	for happening: Happening in happenings:
		if _judge(happening):
			heard.append(happening)


## Work out how loud it is and how much it matters. Returns false if it isn't heard at all.
func _judge(what: Happening) -> bool:
	if not vision.sees(what.at):
		return false
	var is_own := what.is_selected and ear.subject != null
	# Four times as many sound about twice as loud, up to a point.
	var many: float = (
		_pace[int(what.is_selected)][what.key] / what.kind.many_pace if what.is_many else 1.0)
	var doublings := log(maxf(what.count, many)) / log(2.0) if maxf(what.count, many) > 1.0 else 0.0
	what.loudness = (
		what.kind.loudness + ear.loss(what.at, what.in_feed, is_own) + minf(doublings * 1.5, 7.0))
	if what.in_feed and what.kind.is_blow:
		what.loudness += recipe.own_blows_louder if is_own else -recipe.other_blows_less
	var weight := minf(what.kind.weight + doublings * 0.07, 1.0)
	what.rank = what.loudness + weight * WEIGHT_WORTH
	if is_own and what.kind.is_blow:
		what.rank += OWN_FIRST
	return what.loudness > SoundEar.SILENT and (what.in_feed or weight >= ear.needed())


## A free voice, or that of something that matters less. Null if there is none.
func _place_for(what: Happening) -> Voice:
	var most := recipe.feed_voices if what.in_feed else roundi(
		lerpf(recipe.voices_near, recipe.voices_far, ear.zoom))
	var free: Voice = null
	var worst: Voice = null
	var worst_of_kind: Voice = null
	var on := 0
	var on_of_kind := 0
	for voice: Voice in _voices:
		if not voice.player.playing:
			free = voice
			continue
		if voice.in_feed != what.in_feed:
			continue
		on += 1
		if worst == null or voice.rank < worst.rank:
			worst = voice
		if voice.kind == what.kind and (what.kind.afar.is_empty() or voice.player.bus == what.bus):
			on_of_kind += 1
			if worst_of_kind == null or voice.rank < worst_of_kind.rank:
				worst_of_kind = voice
	var victim: Voice = null
	if on_of_kind >= what.kind.most:
		victim = worst_of_kind
	elif on >= most or free == null:
		victim = worst
	else:
		return free
	return victim if victim != null and what.rank > victim.rank + BETTER else null


func _play(voice: Voice, what: Happening) -> void:
	var kind := what.kind
	var is_many := what.is_many or (
		kind.many_pace <= 0.0 and what.count >= kind.many_from and not kind.many.is_empty())
	voice.kind = kind
	voice.rank = what.rank
	voice.in_feed = what.in_feed
	var player := voice.player
	player.stop()
	player.bus = what.bus
	var is_close := what.in_feed and not kind.close.is_empty() and (
		not kind.is_blow or what.is_selected and not is_many)
	var is_afar := what.bus == SoundMixer.AFAR and not kind.afar.is_empty()
	player.stream = (kind.afar if is_afar else kind.close if is_close else kind.many if is_many else kind.sounds).pick_random()
	player.volume_db = what.loudness + (recipe.close_louder if is_close and not kind.is_blow else kind.makeup) - (
		randf() * kind.unevenness)
	player.pitch_scale = randf_range(1.0 - kind.variety, 1.0 + kind.variety)
	SoundMixer.put(player, ear.side(what.at, what.in_feed))
	player.play()


## How many sounds are on.
func count_playing() -> int:
	return _voices.reduce(
		func(sum: int, voice: Voice) -> int: return sum + int(voice.player.playing), 0)
