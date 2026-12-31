## Squad — the members of a unit that consists of several. The unit is one thing for the
## player: it is selected, ordered and hurt as a whole. The squad says where each member is and
## what it fights. UnitManager keeps one in every PlayerUnit whose data has several members.
##
## On the way the members follow their leader in a column, which fits through any gap. Where the
## unit stands they form a line.
class_name Squad
extends RefCounted

## Distance from one member of the column to the next, and how far they walk beside the middle.
const FOLLOW: float = 0.5
const BESIDE: float = 0.18
## How far apart the two rows of a line are, if it has any.
const ROWS_APART: float = 0.44
## How much faster than the unit they walk to catch up.
const HURRY: float = 1.35
## How far a member leaves its place in the line to get at an enemy.
const LUNGE: float = 0.55
## The same on the way, when the squad is out to fight. It stops for enemies a bit closer than
## that, so that those at the end of the column get there too.
const CHARGE: float = 6.0
const CHARGES_AT: float = 2.5
## Angle between members around an enemy, in radians.
const CROWD_ANGLE: float = 0.6
## The leader's way is kept in points this far apart.
const TRAIL_STEP: float = 0.1


class Member:
	var position: Vector3
	var facing: Vector3 = Vector3(0.0, 0.0, 1.0)
	## Where it belongs.
	var place: Vector3
	## Null if it can't fight.
	var weapon: Weapon = null
	## The enemy it fights, or null.
	var target: HordeUnit = null
	## Set while an explosion throws it.
	var flight: Flight = null
	## Seconds in which it can't be thrown again.
	var braced: float = 0.0
	## For drawing, as in PlayerUnit.
	var walked: float = 0.0
	var drawn_at: Vector3 = Vector3.INF
	var pose: int = 0

	const SAVED: Array[StringName] = [&"position", &"facing", &"place", &"braced", &"walked"]

	func save(links: SaveLinks) -> Dictionary:
		var result := SaveLinks.pick(self, SAVED)
		result["weapon"] = weapon.save(links) if weapon != null else {}
		result["target"] = links.number_of(target)
		result["flight"] = Flight.save(flight)
		return result

	func restore(saved: Dictionary, links: SaveLinks) -> void:
		SaveLinks.put(self, SAVED, saved)
		if weapon != null:
			weapon.restore(saved["weapon"], links)
		target = links.native(saved["target"])
		flight = Flight.restore(saved["flight"])


var data: UnitData = null
var members: Array[Member] = []
## What ground they cross, or null.
var travel: Travel = null

## What they fight with, or null.
var _attack: AttackAbility = null
## Of the whole squad.
var _count: KillCount = null
## Where the leader has walked, the oldest point first.
var _trail: PackedVector3Array = PackedVector3Array()
var _is_in_line: bool = false


func _init(p_data: UnitData, at: Vector3, count: KillCount) -> void:
	data = p_data
	_count = count
	_attack = AttackAbility.of(data)
	var move := MoveAbility.of(data)
	travel = move.travel if move != null else null
	for i: int in range(data.members):
		_add_member(at)


## Everybody at a spot, without walking there.
func put_at(at: Vector3) -> void:
	_trail.clear()
	for member: Member in members:
		member.position = at
		member.drawn_at = Vector3.INF


func is_fighting() -> bool:
	return members.any(func(member: Member) -> bool: return member.target != null)


## True while somebody was thrown and isn't back on their feet. The others wait for them.
func is_scattered() -> bool:
	return members.any(func(member: Member) -> bool: return member.flight != null)


func arm(attack: AttackAbility) -> void:
	_attack = attack
	for member: Member in members:
		member.weapon.ability = attack


func forget_targets() -> void:
	for member: Member in members:
		member.target = null


## Let members fall or get up again until there are so many. The one closest to a spot falls
## first. Returns those who fell.
func set_count(count: int, near: Vector3) -> Array[Member]:
	var fallen: Array[Member] = []
	while members.size() > maxi(count, 0):
		var closest := members[0]
		for member: Member in members:
			if member.position.distance_squared_to(near) < closest.position.distance_squared_to(near):
				closest = member
		closest.target = null
		members.erase(closest)
		fallen.append(closest)
	while members.size() < count:
		_add_member(near if members.is_empty() else members[members.size() / 2].position)
	return fallen


func nearest_spot(to: Vector3) -> Vector3:
	var best := members[0].position
	for member: Member in members:
		if member.position.distance_squared_to(to) < best.distance_squared_to(to):
			best = member.position
	return best


## Have the members follow the leader.
func follow(leader: Vector3) -> void:
	if _is_in_line:
		_is_in_line = false
		_trail.clear()
		# Those closest to the way out go first.
		members.sort_custom(func(a: Member, b: Member) -> bool:
			return a.position.distance_squared_to(leader) < b.position.distance_squared_to(leader))
	if _trail.is_empty() or _trail[-1].distance_to(leader) >= TRAIL_STEP:
		_trail.append(leader)
		var most := ceili(data.members * FOLLOW / TRAIL_STEP) + 2
		if _trail.size() > most:
			_trail = _trail.slice(_trail.size() - most)
	for i: int in range(members.size()):
		var back := _trail.size() - 1 - roundi(i * FOLLOW / TRAIL_STEP)
		if back < 0:
			# It waits for its turn.
			members[i].place = members[i].position
			continue
		var ahead := _trail[mini(back + 3, _trail.size() - 1)] - _trail[maxi(back - 3, 0)]
		var beside := Vector3(-ahead.z, 0.0, ahead.x).normalized() * BESIDE
		members[i].place = _trail[back] + (beside if i % 2 == 0 else -beside)


## Have the whole column step to the side with its leader, except for who has no room there.
func step_aside(step: Vector3) -> void:
	for i: int in range(_trail.size()):
		if NavManager.is_open_line(_trail[i] + step, _trail[i] + step, travel):
			_trail[i] += step


## They were somewhere else than behind their leader, and follow it again from here.
func regroup() -> void:
	_is_in_line = true


## Have the members stand close together around a spot. Each goes at most so far now. Returns
## true once they are there.
func crowd(at: Vector3, room: float, step: float) -> bool:
	var are_there := true
	for i: int in range(members.size()):
		var member := members[i]
		var turn := i * 2.4
		member.place = at + Vector3(cos(turn), 0.0, sin(turn)) * room * sqrt((i + 0.5) / members.size())
		_face(member, member.place - member.position)
		member.position = (
			member.place if step == INF else member.position.move_toward(member.place, step))
		are_there = are_there and member.position == member.place
	return are_there


## Have the members form a line on some cells, which can bend. When they have nothing to fight
## they face a direction, or away from the middle of a camp if they are in one.
func line_up(cells: Array[Vector2i], facing: Vector3, camp: DigInPlan.Camp = null) -> void:
	_is_in_line = true
	var spots := PackedVector3Array()
	for cell: Vector2i in cells:
		spots.append(BuildGrid.cell_to_world_center(cell, Vector2i.ONE))
	var length := spots.size()
	var along := (
		(spots[-1] - spots[0]).normalized() if length > 1 and spots[-1] != spots[0]
		else Vector3.RIGHT
	)
	members.sort_custom(func(a: Member, b: Member) -> bool:
		return a.position.dot(along) < b.position.dot(along))
	var has_rows := members.size() > length * 2
	for i: int in range(members.size()):
		var member := members[i]
		var part := (i + 0.5) * length / members.size() - 0.5
		var step := along
		if length > 1:
			var first := clampi(floori(part), 0, length - 2)
			step = spots[first + 1] - spots[first]
			member.place = spots[first] + step * (part - first)
		else:
			member.place = spots[0] + along * part
		if has_rows:
			var across := Vector3(-step.z, 0.0, step.x).normalized()
			member.place += across * ROWS_APART * (0.5 if i % 2 == 0 else -0.5)
		if member.target == null and member.position.distance_to(member.place) < 0.1:
			if camp == null:
				member.facing = facing
			else:
				_face(member, member.place - camp.center)


## Move everybody towards their places, or away from them by at most leash to an enemy.
func walk(speed: float, leash: float, delta: float) -> void:
	for i: int in range(members.size()):
		var member := members[i]
		if member.flight != null:
			member.position = member.flight.move(member.position, delta)
			if not member.flight.is_going_on():
				member.flight = null
				member.braced = Flight.BRACED
			continue
		member.braced = maxf(member.braced - delta, 0.0)
		if member.weapon != null:
			member.weapon.tick(delta)
		var to := member.place
		if member.target != null:
			var at := member.target.spot_towards(to)
			if not member.weapon.ability.is_ranged():
				# Beside the enemy, and those out of the line around it rather than in one spot.
				# With a big one that is closer than its size, or they wouldn't reach it.
				var beside := minf(
					data.radius + member.target.data.radius, member.weapon.ability.reach * 0.9
				)
				var side := (to - at).normalized() * beside
				if not _is_in_line:
					side = side.rotated(Vector3.UP, (i - members.size() * 0.5) * CROWD_ANGLE)
				var out := (at + side - to).limit_length(leash)
				if NavManager.is_open_to(BuildGrid.world_to_cell(to + out), travel):
					to += out
			_face(member, at - member.position)
		var offset := to - member.position
		if offset.length_squared() > 0.0001:
			if member.target == null and offset.length_squared() > 0.01:
				_face(member, offset)
			var next := member.position.move_toward(to, speed * HURRY * delta)
			# Whoever goes at an enemy doesn't cut through walls.
			if member.target == null or NavManager.is_open_to(BuildGrid.world_to_cell(next), travel):
				member.position = next


func _add_member(at: Vector3) -> void:
	var member := Member.new()
	member.position = at
	member.place = at
	if _attack != null:
		member.weapon = Weapon.new(_attack, StatBonus.Stat.UNIT_DAMAGE, UpkeepAbility.of(data))
		member.weapon.count = _count
		# They don't all strike at the same moment.
		member.weapon.cooldown = randf() * _attack.interval
	members.append(member)


static func _face(member: Member, direction: Vector3) -> void:
	direction.y = 0.0
	if direction.length_squared() > 0.0001:
		member.facing = direction.normalized()


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

func save(links: SaveLinks) -> Dictionary:
	return {
		"trail": _trail, "is_in_line": _is_in_line,
		"members": members.map(func(member: Member) -> Dictionary: return member.save(links)),
	}


func restore(saved: Dictionary, links: SaveLinks) -> void:
	_trail = saved["trail"]
	_is_in_line = saved["is_in_line"]
	members.clear()
	for row: Dictionary in saved["members"]:
		_add_member(row["position"])
		members[-1].restore(row, links)
