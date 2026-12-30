## CrowdSounds — the natives as a few crowds, each a sound that grows from footsteps to a roar
## with how many they are. None of them makes a sound of its own as it walks. While something is
## selected, those around that are one more crowd, and those beyond another, both in the direct feed. BattleSound owns it.
class_name CrowdSounds
extends RefCounted

## Seconds to look at everybody once, a few in each frame.
const ROUND: float = 0.25
## Natives are counted per square of so many cells.
const SQUARE: float = 6.0
## How quickly a crowd swells, moves over and dies down, per second.
const EASING: float = 3.0


## A square, or several together.
class Group:
	var count: float = 0.0
	var fighting: float = 0.0
	var sum: Vector3 = Vector3.ZERO

	func middle() -> Vector3:
		return sum / maxf(count, 0.001)


class Crowd:
	## One for each CrowdLayer.
	var players: Array[AudioStreamPlayer3D] = []
	var in_feed: bool = false
	var at: Vector3 = Vector3.ZERO
	var count: float = 0.0
	var fury: float = 0.0
	## What it is becoming.
	var next: Group = null
	var side: float = 0.0


var recipe: SoundRecipe = null
var ear: SoundEar = null
var horde_manager: HordeManager = null

## Those of the recipe, and the march of whoever lives here.
var _layers: Array[CrowdLayer] = []
var _crowds: Array[Crowd] = []
var _near: Crowd = null
## Those too far away for that, but still in the direct feed.
var _beyond: Crowd = null
var _squares: Dictionary = {}
var _around: Group = Group.new()
var _behind: Group = Group.new()
var _next: int = 0


func fill(mixer: SoundMixer) -> void:
	_layers = recipe.crowd_layers.duplicate()
	var people := horde_manager.map.civilization if horde_manager.map != null else null
	if people != null and people.march != null:
		_layers.append(people.march)
	for i: int in range(recipe.most_crowds + 2):
		var crowd := Crowd.new()
		crowd.in_feed = i >= recipe.most_crowds
		var bus := (
			SoundMixer.CROWDS if not crowd.in_feed
			else SoundMixer.DIRECT if i == recipe.most_crowds else SoundMixer.AFAR)
		for layer: CrowdLayer in _layers:
			var player := mixer.make_player(bus)
			player.stream = layer.sound
			crowd.players.append(player)
		if i == recipe.most_crowds:
			_near = crowd
		elif crowd.in_feed:
			_beyond = crowd
		else:
			_crowds.append(crowd)


func update(delta: float) -> void:
	_count(delta)
	for crowd: Crowd in _crowds:
		_play(crowd, delta)
	if ear.subject == null:
		_near.next = null
		_beyond.next = null
	_play(_near, delta)
	_play(_beyond, delta)


func _count(delta: float) -> void:
	var units := horde_manager.units
	var end := mini(_next + ceili(units.size() * minf(delta / ROUND, 1.0)), units.size())
	for i: int in range(_next, end):
		var unit := units[i]
		if not unit.is_seen or unit.state == HordeUnit.State.DEAD:
			continue
		var at := unit.position
		var share := 1.0
		if unit.territory != null and unit.chase_left <= 0.0:
			share = recipe.idle_share
		var is_fighting := unit.state == HordeUnit.State.ATTACKING
		var square := Vector2i(int(at.x / SQUARE), int(at.z / SQUARE))
		var group: Group = _squares.get(square)
		if group == null:
			group = Group.new()
			_squares[square] = group
		group.count += share
		group.sum += at * share
		if is_fighting:
			group.fighting += share
		if ear.is_in_feed(at):
			var group_there := _behind if ear.place(at) == SoundMixer.AFAR else _around
			group_there.count += share
			group_there.sum += at * share
			group_there.fighting += share if is_fighting else 0.0
	_next = end
	if end >= units.size():
		_next = 0
		_form_crowds()
		_near.next = _around if _around.count > 0.0 else null
		_beyond.next = _behind if _behind.count > 0.0 else null
		_squares = {}
		_around = Group.new()
		_behind = Group.new()


## Put squares together, beginning with the fullest one, and match the crowds to those before, so
## that a sound stays with its crowd.
func _form_crowds() -> void:
	var width := lerpf(recipe.crowd_width_near, recipe.crowd_width_far, ear.zoom)
	var squares: Array = _squares.values()
	squares.sort_custom(func(a: Group, b: Group) -> bool: return a.count > b.count)
	var groups: Array[Group] = []
	for square: Group in squares:
		var home: Group = null
		for group: Group in groups:
			if group.middle().distance_to(square.middle()) <= width:
				home = group
				break
		if home == null:
			# The last one takes in whoever is left over nearby, and others stay unheard.
			if groups.size() >= recipe.most_crowds * 2:
				continue
			home = Group.new()
			groups.append(home)
		home.count += square.count
		home.fighting += square.fighting
		home.sum += square.sum
	groups.sort_custom(func(a: Group, b: Group) -> bool: return _rank(a) > _rank(b))
	groups = groups.slice(0, recipe.most_crowds)

	var free := _crowds.duplicate()
	for crowd: Crowd in _crowds:
		crowd.next = null
	for group: Group in groups:
		var best: Crowd = null
		var least := INF
		for crowd: Crowd in free:
			# One that is silent can go anywhere, but one that is on should stay close.
			var away := 1000.0 if crowd.count < 0.5 else crowd.at.distance_to(group.middle())
			if away < least:
				least = away
				best = crowd
		free.erase(best)
		best.next = group
		if best.count < 0.5:
			best.at = group.middle()
			best.side = ear.side(best.at, false)


func _rank(group: Group) -> float:
	return log(group.count + 0.01) * 6.0 + ear.loss(group.middle(), false)


func _play(crowd: Crowd, delta: float) -> void:
	var weight := 1.0 - exp(-EASING * delta)
	if crowd.next != null:
		crowd.count = lerpf(crowd.count, crowd.next.count, weight)
		crowd.at = crowd.at.lerp(crowd.next.middle(), weight)
		crowd.fury = lerpf(crowd.fury, crowd.next.fighting / crowd.next.count, weight)
	else:
		crowd.count = lerpf(crowd.count, 0.0, weight)
	crowd.side = lerpf(crowd.side, ear.side(crowd.at, crowd.in_feed), minf(weight * 3.0, 1.0))
	var loss := ear.loss(crowd.at, crowd.in_feed) + recipe.fury * crowd.fury
	for i: int in range(crowd.players.size()):
		var layer := _layers[i]
		var player := crowd.players[i]
		var share := layer.share_of(crowd.count)
		if not crowd.in_feed:
			# What matters too little for this distance fades out, instead of being cut off.
			share *= smoothstep(-0.15, 0.05, layer.weight - ear.needed())
		var loudness := layer.loudness + loss + linear_to_db(maxf(share, 0.0001))
		if loudness < SoundEar.SILENT:
			if player.playing:
				player.stop()
			continue
		player.volume_db = loudness
		SoundMixer.put(player, crowd.side)
		if not player.playing:
			# Somewhere in it, so that two crowds aren't the same.
			player.play(randf() * layer.sound.get_length())


## How large the crowds are that are heard, largest first.
func sizes() -> Array:
	var result := _crowds.map(func(crowd: Crowd) -> int: return roundi(crowd.count))
	result.sort()
	result.reverse()
	return result
