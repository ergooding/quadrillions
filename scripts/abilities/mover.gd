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


func can_move() -> bool:
	return ability != null


func speed_now() -> float:
	return minf(speed, pace)


func follow(path: PackedVector3Array) -> void:
	if can_move():
		_path = path
		_next = 0


func is_walking() -> bool:
	return _next < _path.size()


## Go on along the path from a position. Returns the new position.
func walk(from: Vector3, delta: float) -> Vector3:
	if not can_move():
		return from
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
	return from


func face(direction: Vector3) -> void:
	direction.y = 0.0
	if direction.length_squared() > 0.0001:
		facing = direction.normalized()
