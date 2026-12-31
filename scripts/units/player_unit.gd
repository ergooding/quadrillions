## PlayerUnit — lightweight data object for one of the player's units, NOT a
## scene node. UnitManager owns them all and drives all logic.
class_name PlayerUnit
extends RefCounted

## What the player last told it to do. Every order ends in GUARD, except
## PATROL and HOLD.
enum Order {
	GUARD,    ## go after enemies that come near its post, and then return to it
	MOVE,     ## go to its post without stopping to fight
	ADVANCE,  ## go to its post, and fight what it meets on the way
	ATTACK,   ## go after its prey until that is dead
	PATROL,   ## go back and forth between its post and patrol_from, and fight what it meets
	HOLD,     ## fight what it can reach, but never leave its post
}

## Those who wade sink in no further than this share of their height, from the surface.
const UNDER_WATER: float = 0.45

## What a saved game has of it as it is. save adds the rest.
const SAVED: Array[StringName] = [
	&"position", &"hp", &"_full", &"post", &"has_task", &"task_spot", &"was_sent",
	&"is_under_way", &"order", &"patrol_from", &"is_off_duty", &"place", &"has_checked_way",
	&"stand_facing", &"settle_left", &"dug_for", &"pack_left", &"work_shown", &"walked",
	&"worked", &"braced", &"fades_in", &"decoy_left", &"has_risen", &"was_climbing",
	&"mend_left", &"think_left", &"grudge_left", &"strikes_back", &"is_walled",
]

## Stats shared by every unit of this type.
var data: UnitData = null

var position: Vector3 = Vector3.ZERO
var hp: float = 0.0
## The last hit on it.
var blow: Blow = null
## The most it could have when that last changed.
var _full: float = 0.0

## Where it stands guard, and returns to after a fight.
var post: Vector3 = Vector3.ZERO

## Where it has been sent to work. It only goes back to its post without a task.
var has_task: bool = false
var task_spot: Vector3 = Vector3.ZERO

## True once the player has sent it somewhere itself, until its building's flag moves.
## Its post is where it was sent.
var was_sent: bool = false
## True until it gets there. It takes no other work on the way.
var is_under_way: bool = false

var order: Order = Order.GUARD
## The other end of its patrol.
var patrol_from: Vector3 = Vector3.ZERO
## Orders for after this one, the next one first. UnitOrders hands them out.
var queued: Array[UnitOrders.Order] = []
## The enemy it was ordered to attack, or null.
var prey: HordeUnit = null
## True after the player told it to stop or hold. It takes no work until its next order.
var is_off_duty: bool = false

## The building that trained it, as an instance id.
var trainer_id: int = 0
## Differs between units, so that they don't all look the same while they are thrown.
var place: int = 0

## The enemy it is fighting or going after, or null.
var target: HordeUnit = null

## Who hurt it, or null, and seconds until it forgets that. See UnitManager._assailant_of.
var assailant: HordeUnit = null
var grudge_left: float = 0.0
## True from when it goes after that one until it has nothing to fight any more.
var strikes_back: bool = false

## How it moves, and what it fights with. The weapon is null if it can't fight.
var mover: Mover = null
var weapon: Weapon = null
## What it fights with when something is close enough, or null. See AttackAbility.at_close.
var close_weapon: Weapon = null
## The one it used last.
var weapon_shown: Weapon = null

## What it has killed, all members of a squad together.
var count: KillCount = KillCount.new()

## What ground it crosses and how, or null.
var travel: Travel = null
## The same for the group it was sent with, or null: they only take ways that all of them can.
var together: Travel = null
## Who goes ahead of whom there, or null.
var march: Formation.March = null
## Set while it is beside its way, to let others of its group pass or to pass them.
var is_aside: bool = false
## True once it has looked for the way to where it was sent last.
var has_checked_way: bool = false
## Set while it waits for an elevator or is on it.
var ride: Elevators.Ride = null

## Its members, or null if it is a single one. Then position is where the leader is, and the
## members have weapons of their own.
var squad: Squad = null
## Null if it doesn't close the way, or not now.
var block: BlockAbility = null
## How it closes the way in a shield wall, or null if it can't form one, and whether it is in one.
var wall: BlockAbility = null
var is_walled: bool = false
## The cells it closes, or is going to once it has got there, from one end of its line to the
## other. Empty if it isn't to stand anywhere. BuildGrid knows whether it does already.
var stand: Array[Vector2i] = []
## Where its line looks.
var stand_facing: Vector3 = Vector3(0.0, 0.0, 1.0)
## Seconds until it closes them.
var settle_left: float = 0.0

## Null if it can't dig in.
var dig_in: DigInAbility = null
## Where it is dug in with others, or going to be. Null if it isn't.
var camp: DigInPlan.Camp = null
## Seconds that it has dug, and until it can walk again after it was dug in.
var dug_for: float = 0.0
var pack_left: float = 0.0

## Seconds that it still shows that it is working.
var work_shown: float = 0.0
## How far it has walked and worked, where it was drawn last and in which pose.
var walked: float = 0.0
var worked: float = 0.0
var pose: int = 0
var drawn_at: Vector3 = Vector3.INF
## How far under water the ground is where one of it was drawn last.
var depth: float = 0.0

## Set while an explosion throws it. In a squad every member has its own instead.
var flight: Flight = null
## Seconds in which it can't be thrown again.
var braced: float = 0.0

## Null if natives notice it like any other.
var notice: NoticeAbility = null
## A double that another one left behind, and seconds until it is gone.
var is_double: bool = false
var fades_in: float = 0.0
## Seconds until it can leave a double, if it does that.
var decoy_left: float = 0.0
## True once it got up after it was killed.
var has_risen: bool = false
## True if it was on a cliff a moment ago.
var was_climbing: bool = false

## How long it has been standing, in looks of Crowding.
var stood_for: int = 0
## Where Crowding found room for it while it fights, or INF.
var room_at: Vector3 = Vector3.INF
## The enemy that it wants to get at, but there is no room beside it yet. Or null.
var waits_for: HordeUnit = null
## The last one like that, and seconds in which it goes for any other one first.
var avoids: HordeUnit = null
var avoids_left: float = 0.0
## The enemy with no room beside it that it is going past, on its way further. Or null.
var slips_past: HordeUnit = null
## True once it went past one. Until it gets there, it doesn't turn back for those behind it.
var has_slipped: bool = false

## Set when the way to the post or task must be worked out again.
var needs_path: bool = false

## Seconds until it heals those around it again, if it does that.
var mend_left: float = 0.0

## Seconds until it looks around again.
var think_left: float = 0.0


func _init(p_data: UnitData) -> void:
	data = p_data
	count.by = p_data.id
	hp = max_health()
	_full = hp
	mover = Mover.new(MoveAbility.of(data))
	var attack := AttackAbility.of(data)
	if attack != null:
		weapon = Weapon.new(attack, StatBonus.Stat.UNIT_DAMAGE, UpkeepAbility.of(data))
		weapon.count = count
		weapon_shown = weapon
		if attack.at_close != null:
			close_weapon = Weapon.new(
				attack.at_close, StatBonus.Stat.UNIT_DAMAGE, UpkeepAbility.of(data))
			close_weapon.count = count
	if mover.can_move():
		travel = mover.ability.travel
	_take_block()
	dig_in = DigInAbility.of(data)
	notice = NoticeAbility.of(data)
	if data.members > 1:
		squad = Squad.new(data, position, count)


## Stay as hurt as it is, now that it may have more or less health at most.
func keep_share() -> void:
	hp *= max_health() / _full
	_full = max_health()


## Take on what its type can do now, after an upgrade.
func refresh() -> void:
	keep_share()
	mover.improve(MoveAbility.of(data))
	if mover.can_move():
		travel = mover.ability.travel
	_take_block()
	dig_in = DigInAbility.of(data)
	notice = NoticeAbility.of(data)
	var attack := AttackAbility.of(data)
	if attack != null:
		if close_weapon != null:
			close_weapon.ability = attack.at_close
		arm(dig_in.improved(attack) if is_dug_in() else attack)


func _take_block() -> void:
	block = BlockAbility.of(data)
	wall = block if block != null and block.is_on_order else null
	if wall != null and not is_walled:
		block = null
	mover.burden = wall.wall_pace if wall != null and is_walled else 1.0


## Raise its shield to stand in a wall with others, or lower it. UnitManager gives it its place.
func set_walled(value: bool) -> void:
	is_walled = value
	_take_block()


## What it does once it is where it was sent: those who are dug in or in a shield wall never
## leave their place by themselves.
func order_at_rest() -> Order:
	return Order.GUARD if camp == null and not is_walled else Order.HOLD


## Put it somewhere without walking there.
func put_at(at: Vector3) -> void:
	position = at
	if squad != null:
		squad.put_at(at)


## Where everybody of it is.
func bodies() -> PackedVector3Array:
	if squad == null:
		return PackedVector3Array([position])
	var result := PackedVector3Array()
	for member: Squad.Member in squad.members:
		result.append(member.position)
	return result


## Whoever of it is closest to a spot. That is where it gets hit.
func nearest_spot(to: Vector3) -> Vector3:
	if squad != null and not squad.members.is_empty():
		return squad.nearest_spot(to)
	if width() <= 1:
		return position
	var half := Vector3(1.0, 0.0, 1.0) * (width() * 0.5 - 0.25)
	return position + (to - position).clamp(-half, half)


## How many cells it is wide.
func width() -> int:
	return 1 if travel == null else travel.width


## How many natives of a wave come after it at a time. See Holding.
func draws() -> int:
	return block.holds if block != null and BuildGrid.has_stand(self) else data.draws


## How many times as far as others natives notice it from, and how long they go on after it.
func noticed() -> float:
	return 1.0 if notice == null else notice.distance


func chased() -> float:
	return 1.0 if notice == null else notice.patience


## All that it fights with.
func weapons() -> Array[Weapon]:
	var result: Array[Weapon] = []
	if squad != null:
		for member: Squad.Member in squad.members:
			if member.weapon != null:
				result.append(member.weapon)
	if weapon != null:
		result.append(weapon)
	if close_weapon != null:
		result.append(close_weapon)
	return result


## True while it is on a cliff, where it can't do anything else.
func is_climbing() -> bool:
	return travel != null and travel.is_climbing(position)


## True while a blow it has begun is on its way.
func is_winding_up() -> bool:
	return (weapon != null and weapon.winding > 0.0) or (
		close_weapon != null and close_weapon.winding > 0.0)


## Where it is drawn: on the ground, or on the platform of an elevator.
func shown_at(spot: Vector3) -> Vector3:
	depth = 0.0
	if ride != null and ride.is_aboard:
		return Vector3(spot.x, ride.height, spot.z)
	var result := Terrain.lift(spot)
	if travel != null and travel.wades > 0.0:
		depth = Terrain.map.depth_near(spot)
		if depth > 0.0:
			result.y += Terrain.water_level(depth) - minf(depth, data.height * UNDER_WATER)
	return result


## How far a spot is from it: from the cells it closes, or else from the nearest of it.
func distance_to(at: Vector3) -> float:
	if BuildGrid.has_stand(self):
		var spot := Vector2(at.x, at.z)
		var nearest := INF
		for cell: Vector2i in BuildGrid.stands()[self]:
			nearest = minf(nearest, spot.distance_squared_to(
				spot.clamp(Vector2(cell), Vector2(cell + Vector2i.ONE))))
		return sqrt(nearest)
	return at.distance_to(nearest_spot(at))


## How many of its members its health is enough for.
func members_left() -> int:
	return ceili(hp / max_health() * data.members)


## With the bonuses of now.
func max_health() -> float:
	return UnitData.capped(data.full_health() * (1.0 + trophies()))


## The share of damage and health that it has gained by the buildings it brought down.
func trophies() -> float:
	if count.wrecked == 0:
		return 0.0
	var trophy := TrophyAbility.of(data)
	return trophy.share_for(count.wrecked) if trophy != null else 0.0


## True once it has finished digging in.
func is_dug_in() -> bool:
	return camp != null and dug_for >= dig_in.dig_time


## It no longer belongs to where it dug in.
func leave_camp() -> void:
	if camp != null:
		camp = null
		dug_for = 0.0
		arm(AttackAbility.of(data))


## What is left of a hit on it.
func damage_share() -> float:
	return dig_in.damage_share(max_health()) if is_dug_in() else 1.0


## How much has to be done to a healthy one to get through it.
func toughness(is_dug: bool) -> float:
	return max_health() / (dig_in.damage_share(max_health()) if is_dug else 1.0)


## Its attack as it is now, or null.
func attack() -> AttackAbility:
	return null if weapon == null else weapon.ability


## Give everybody of it another attack.
func arm(attack_now: AttackAbility) -> void:
	if weapon == null:
		return
	weapon.ability = attack_now
	if squad != null:
		squad.arm(attack_now)


## True if light ones run past its feet while it draws the fire: it closes the way, or has more
## than light armor.
func is_larger() -> bool:
	return block != null or ArmorAbility.kind_of(data) > ArmorAbility.Kind.LIGHT


## True on its way somewhere, if it fights those it meets.
func advances() -> bool:
	return is_under_way and order in [Order.ADVANCE, Order.PATROL]


## True if somewhere is behind it on the way to its post.
func has_behind(spot: Vector3) -> bool:
	return (spot - position).dot(post - position) < 0.0


## Have it look busy for a moment. Whoever gives it work calls this while it works.
func show_work() -> void:
	work_shown = 0.2


func is_alive() -> bool:
	return hp > 0.0


## False while an order of the player comes before any work.
func takes_work() -> bool:
	return is_alive() and not is_under_way and not is_off_duty and queued.is_empty()


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

## Its path isn't saved, because it finds that again. Elevators saves the rides.
func save(links: SaveLinks) -> Dictionary:
	var result := SaveLinks.pick(self, SAVED)
	result.merge({
		"trainer": links.number_of_id(trainer_id), "kills": count.kills,
		"wrecked": count.wrecked,
		"prey": links.number_of(prey), "target": links.number_of(target),
		"assailant": links.number_of(assailant),
		"stand": stand, "closes": BuildGrid.stands().get(self, []),
		"mover": SaveLinks.pick(mover, [&"speed", &"pace", &"held", &"facing"]),
		"weapon": weapon.save(links) if weapon != null else {},
		"close_weapon": close_weapon.save(links) if close_weapon != null else {},
		"shows_close": weapon_shown != null and weapon_shown == close_weapon,
		"together": Travel.save_together(together),
		"march": links.place_of_shared(march), "camp": links.place_of_shared(camp),
		"flight": Flight.save(flight),
		"squad": squad.save(links) if squad != null else {},
		"queued": queued.filter(func(next: UnitOrders.Order) -> bool: return next.is_open(links)).map(
			func(next: UnitOrders.Order) -> Dictionary: return next.save(self, links)),
	})
	return result


## Take on what was saved. Everybody it may name has to be there already.
func restore(saved: Dictionary, links: SaveLinks) -> void:
	SaveLinks.put(self, SAVED, saved)
	_take_block()
	count.wrecked = saved.get("wrecked", 0)
	keep_share()   # in case its type has another health by now
	trainer_id = links.id_of(saved["trainer"])
	count.kills = saved.get("kills", 0)
	prey = links.native(saved["prey"])
	target = links.native(saved["target"])
	assailant = links.native(saved.get("assailant", SaveLinks.NONE))
	if order == Order.ATTACK and prey == null:
		# It fell at the very moment that the game was saved.
		order = Order.GUARD
		is_under_way = false
		post = position
	stand.assign(saved["stand"])
	SaveLinks.put(mover, [&"speed", &"pace", &"held", &"facing"], saved["mover"])
	camp = links.shared_at(saved["camp"]) as DigInPlan.Camp
	march = links.shared_at(saved["march"]) as Formation.March
	together = Travel.restore_together(saved["together"])
	flight = Flight.restore(saved["flight"])
	if squad != null and not saved["squad"].is_empty():
		squad.restore(saved["squad"], links)
	if weapon != null:
		weapon.restore(saved["weapon"], links)
		if is_dug_in():
			arm(dig_in.improved(AttackAbility.of(data)))
	if close_weapon != null:
		close_weapon.restore(saved["close_weapon"], links)
		if saved["shows_close"]:
			weapon_shown = close_weapon
	for next: Dictionary in saved["queued"]:
		queued.append(UnitOrders.Order.restored(self, next, links))
	if not saved["closes"].is_empty():
		var cells: Array[Vector2i] = []
		cells.assign(saved["closes"])
		BuildGrid.take_stand(self, stand if cells == stand else cells)
	needs_path = true
