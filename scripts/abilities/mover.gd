## Mover — the movement of one unit or building during play: the path it follows and which
## way it faces. Whoever owns it finds the paths and keeps the position.
class_name Mover
extends RefCounted

## Null for something that stays where it is. It can still turn.
var ability: MoveAbility = null

## World units per second.
var speed: float = 0.0

## It walks no faster than this, to stay with others.
var pace: float = INF

## The share of its speed that what it carries leaves it, such as a raised shield.
var burden: float = 1.0

## The share of that it goes with while it waits for others. See Formation.March.
var held: float = 1.0

## What is left of its speed on the ground it is on.
var ground_pace: float = 1.0

## The elevator it has come to and is to go on with, or null. Elevators takes it from there.
var lift: Lift = null

var facing: Vector3 = Vector3(0.0, 0.0, 1.0)

var _path: PackedVector3Array = PackedVector3Array()
## The next point on the path.
var _next: int = 0


func _init(p_ability: MoveAbility) -> void:
	change(p_ability)


## Move like this from now on, along the same path.
func change(p_ability: MoveAbility) -> void:
	ability = p_ability
	if can_move():
		speed = ability.pick_speed()


## The same, but it keeps its place among faster and slower ones of its type.
func improve(p_ability: MoveAbility) -> void:
	var share := speed / ability.speed if can_move() else 1.0
	ability = p_ability
	if can_move():
		speed = ability.speed * share


func can_move() -> bool:
	return ability != null


## As fast as it can go on open ground by itself.
func own_speed() -> float:
	return speed * burden


func speed_now() -> float:
	return minf(own_speed(), pace) * held * ground_pace


func follow(path: PackedVector3Array) -> void:
	if can_move():
		_path = path
		_next = 0
		lift = null


## Where its path ends, or INF without one.
func goal() -> Vector3:
	return Vector3.INF if _path.is_empty() else _path[-1]


## The next point on its path, or INF without one.
func next_spot() -> Vector3:
	return _path[_next] if _next < _path.size() else Vector3.INF


## How far it still has to go along its path.
func distance_left(from: Vector3) -> float:
	var result := 0.0
	for i: int in range(_next, _path.size()):
		result += from.distance_to(_path[i])
		from = _path[i]
	return result


## The same, but to another spot than where its path ends, such as where its whole group goes.
func distance_left_to(from: Vector3, to: Vector3) -> float:
	var result := 0.0
	for i: int in range(_next, _path.size() - 1):
		result += from.distance_to(_path[i])
		from = _path[i]
	return result + from.distance_to(to)


## Spots on its path, so far apart, up to so far ahead.
func spots_ahead(from: Vector3, far: float, step: float) -> PackedVector3Array:
	var result := PackedVector3Array()
	var gone := step   # up to the next spot
	for i: int in range(_next, _path.size()):
		var length := from.distance_to(_path[i])
		while gone <= length and result.size() * step < far:
			result.append(from.lerp(_path[i], gone / length))
			gone += step
		if result.size() * step >= far:
			break
		gone -= length
		from = _path[i]
	return result


func is_walking() -> bool:
	return _next < _path.size() or lift != null


## Go on along the path from a position. Returns the new position.
func walk(from: Vector3, delta: float) -> Vector3:
	if not can_move():
		return from
	if lift != null:
		return from
	if ability.travel != null:
		ground_pace = ability.travel.pace_at(from)
	var step := speed_now() * delta
	while step > 0.0 and is_walking():
		var offset := _path[_next] - from
		var distance := offset.length()
		face(offset)
		if distance > step:
			return from + offset / distance * step
		from = _path[_next]
		_next += 1
		step -= distance
		if _next < _path.size():
			lift = NavManager.lift_between(from, _path[_next])
			if lift != null:
				return from
	return from


func face(direction: Vector3) -> void:
	direction.y = 0.0
	if direction.length_squared() > 0.0001:
		facing = direction.normalized()
