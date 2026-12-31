## BurningBodies — the natives and units of the player that are on fire themselves, everybody in
## a squad on their own. Fire makes it, tells it who may catch fire, and has it go on with every
## step of the weather.
##
## Whoever burns takes damage until they go out, wherever they walk. How well they burn follows
## from what they are made of; see Substance. They set nothing else on fire, so that a firebreak
## holds, unless the faction has a doctrine by which the dead light others: see Creed.
class_name BurningBodies
extends Node3D

const MOST_FLAMES: int = 3000
## With more on fire than this, each of them has fewer flames.
const CROWD: int = 150
## Whoever can be seen from this far outside the screen is drawn.
const OFF_SCREEN: float = 3.0
const TALLEST: float = 8.0
## Seconds that flames take to grow and to die down.
const GROWS: float = 0.35
const DIES_DOWN: float = 1.2
## Seconds between two puffs of smoke from one of them, and how many there are at most in a
## second from all together.
const PUFF_INTERVAL: float = 0.3
const MOST_PUFFS: float = 350.0
## How far flames trail behind whoever runs, for each cell per second, and at most.
const TRAILS: float = 0.09
const MOST_TRAIL: float = 0.35


## One who burns: a native, a single unit, or one member of a squad.
class Torch:
	var native: HordeUnit = null
	var unit: PlayerUnit = null
	## Null for a single one.
	var member: Squad.Member = null
	var left: float = 0.0
	## Only looks: how long it has burnt, what sets it apart from others, seconds until it
	## smokes, where it was drawn last and how its flames trail.
	var age: float = 0.0
	var variation: float = randf()
	var puff_left: float = randf() * PUFF_INTERVAL
	var drawn_at: Vector3 = Vector3.INF
	var trail: Vector2 = Vector2.ZERO

	func body() -> RefCounted:
		return native if native != null else member if member != null else unit

	func data() -> EntityData:
		return native.data if native != null else unit.data

	## Flat, where one sees it.
	func spot() -> Vector3:
		return native.shown_position() if native != null else (
			member.position if member != null else unit.position)

	func flight() -> Flight:
		return native.flight if native != null else member.flight if member != null else unit.flight

	func is_alive() -> bool:
		if native != null:
			return native.state != HordeUnit.State.DEAD
		return unit.is_alive() and (member == null or member in unit.squad.members)


# Set by Fire before add_child.
var recipe: FireRecipe = null
var weather: Weather = null
var horde_manager: HordeManager = null
var unit_manager: UnitManager = null

var _torches: Dictionary = {}   # HordeUnit, PlayerUnit or Squad.Member -> Torch
var _flames: MultiMesh = null
var _glow: MultiMesh = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	horde_manager.native_fell.connect(_on_native_fell)
	horde_manager.burning = self


## The flames are shaped like those of Fire.
func set_look(flame: Mesh, material: Material) -> void:
	# Small flames would look pale in the same colors, and these hang in the air.
	var own := material.duplicate() as ShaderMaterial
	own.set_shader_parameter("foot", 0.2)
	own.set_shader_parameter("low", Color(1.0, 0.56, 0.08))
	own.set_shader_parameter("high", Color(0.88, 0.13, 0.02))
	_flames = _add_mesh(flame, weather.follow(own), MOST_FLAMES)
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	var glow := ShaderMaterial.new()
	glow.shader = preload("res://scripts/fire/glow.gdshader")
	_glow = _add_mesh(quad, weather.follow(glow), MOST_FLAMES)


func _add_mesh(mesh: Mesh, material: Material, count: int) -> MultiMesh:
	var result := MultiMesh.new()
	result.transform_format = MultiMesh.TRANSFORM_3D
	result.use_custom_data = true
	result.mesh = mesh
	result.instance_count = count
	result.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = result
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var side := float(BuildGrid.GRID_SIZE)
	node.custom_aabb = AABB(Vector3(0.0, -5.0, 0.0), Vector3(side, 40.0, side))
	add_child(node)
	return result


# ---------------------------------------------------------------------------
# Catching fire
# ---------------------------------------------------------------------------

func count() -> int:
	return _torches.size()


## True if a native, or anybody of a unit of the player, is on fire.
func is_burning(body: RefCounted) -> bool:
	if _torches.has(body):
		return true
	var unit := body as PlayerUnit
	return unit != null and unit.squad != null and unit.squad.members.any(
		func(member: Squad.Member) -> bool: return _torches.has(member))


## Something that starts fires hits a spot. Like its damage, that only reaches the other side.
func ignite(at: Vector3, radius: float, chance: float, by_player: bool, luck: RandomNumberGenerator) -> void:
	radius = maxf(radius, recipe.body_reach)
	if by_player:
		for native: HordeUnit in horde_manager.index.around(at, radius):
			if native.spot_towards(at).distance_to(at) <= radius:
				try_native(native, chance, luck)
		return
	for unit: PlayerUnit in unit_manager.units:
		if unit.squad == null:
			if unit.nearest_spot(at).distance_to(at) <= radius:
				try_unit(unit, null, chance, luck)
			continue
		for member: Squad.Member in unit.squad.members:
			if member.position.distance_to(at) <= radius:
				try_unit(unit, member, chance, luck)


func try_native(native: HordeUnit, chance: float, luck: RandomNumberGenerator) -> void:
	# The natives keep their buildings from burning; see Fire.
	if native.state == HordeUnit.State.DEAD or native.is_building():
		return
	if _catches(native.data, native.position, chance, luck):
		_set_alight(native, _burn_time(native.data, luck))


func _set_alight(native: HordeUnit, seconds: float) -> void:
	var is_new := not _torches.has(native)
	_light(native, null, null, seconds + Progress.creed.burns_longer)
	if is_new:
		horde_manager.react(Reaction.Trigger.CAUGHT_FIRE, native, native.poisoned_by)


func put_out(native: HordeUnit) -> void:
	_torches.erase(native)


## One who burns passes it on in dying, to the closest who don't burn yet.
func _on_native_fell(native: HordeUnit) -> void:
	var creed := Progress.creed
	if creed.burning_spreads <= 0.0 or not _torches.has(native):
		return
	var at := native.drawn_position()
	if weather != null and recipe.soaked(weather.at(at)) >= 1.0:
		return
	var near := horde_manager.index.within(at, creed.burning_reach).filter(
		func(other: HordeUnit) -> bool:
			return (
				other.state != HordeUnit.State.DEAD and not other.is_building()
				and not _torches.has(other) and other.data.made_of() != null
				and other.data.made_of().flammability > 0.0))
	near.sort_custom(func(a: HordeUnit, b: HordeUnit) -> bool:
		return a.position.distance_squared_to(at) < b.position.distance_squared_to(at))
	for other: HordeUnit in near.slice(0, roundi(creed.burning_spreads)):
		_set_alight(other, other.data.made_of().burn_time * randf_range(0.7, 1.3))


## member is null for a single one.
func try_unit(
		unit: PlayerUnit, member: Squad.Member, chance: float, luck: RandomNumberGenerator) -> void:
	if unit.is_alive() and _catches(
		unit.data, unit.position if member == null else member.position, chance, luck
	):
		_light(null, unit, member, _burn_time(unit.data, luck))


func _catches(data: EntityData, at: Vector3, chance: float, luck: RandomNumberGenerator) -> bool:
	return data.made_of() != null and data.made_of().flammability > 0.0 and luck.randf() < (
		chance * data.made_of().flammability * (1.0 - recipe.soaked(weather.at(at))))


func _burn_time(data: EntityData, luck: RandomNumberGenerator) -> float:
	return data.made_of().burn_time * luck.randf_range(0.7, 1.3)


## Whoever burns already burns on for longer.
func _light(native: HordeUnit, unit: PlayerUnit, member: Squad.Member, seconds: float) -> Torch:
	var torch := Torch.new()
	torch.native = native
	torch.unit = unit
	torch.member = member
	torch = _torches.get(torch.body(), torch)
	torch.left = maxf(torch.left, seconds)
	_torches[torch.body()] = torch
	return torch


# ---------------------------------------------------------------------------
# Burning
# ---------------------------------------------------------------------------

## Everybody on fire is hurt, and burns down a bit.
func step(time: float) -> void:
	for body: RefCounted in _torches.keys():
		var torch: Torch = _torches[body]
		# Somebody of the same squad may have died a moment ago.
		if not torch.is_alive():
			continue
		var at := torch.spot()
		torch.left -= time * lerpf(1.0, recipe.rain_quench, recipe.soaked(weather.at(at)))
		if torch.native != null:
			horde_manager.burn(
				torch.native, time * recipe.body_damage_to(torch.data().max_health))
		else:
			unit_manager.damage(
				torch.unit, time * recipe.body_damage_to(
					torch.unit.max_health() / torch.unit.data.members),
				at, Blow.new(Blow.Cause.FIRE))
		if torch.left <= 0.0:
			_torches.erase(body)
	_forget_the_dead()


## The body of a native burns on until it is gone. How the player's units die, Deaths shows.
func _forget_the_dead() -> void:
	for body: RefCounted in _torches.keys():
		var torch: Torch = _torches[body]
		if not torch.is_alive() and not (
			torch.native != null and torch.native.flight != null
			and torch.native.flight.is_body_there()
		):
			_torches.erase(body)


# ---------------------------------------------------------------------------
# Drawing
# ---------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if _torches.is_empty() and _flames.visible_instance_count == 0:
		return
	_forget_the_dead()
	draw(delta)


## Also called once for a game that is loaded while time stands still.
func draw(delta: float) -> void:
	var area := horde_manager.camera_rig.area_in_view(TALLEST, OFF_SCREEN)
	var puff_interval := maxf(PUFF_INTERVAL, _torches.size() / MOST_PUFFS)
	var tongues := 0
	var glows := 0
	for torch: Torch in _torches.values():
		torch.age += delta
		var at := torch.spot()
		if not area.has_point(Vector2(at.x, at.z)) or (
			torch.native != null and not torch.native.is_seen
		):
			torch.drawn_at = Vector3.INF
			continue
		_follow(torch, at, delta)
		var size := torch.native.size if torch.native != null else 1.0
		var height: float = torch.data().height * size
		var radius: float = torch.data().radius * size
		var feet := _feet_of(torch, at)
		var flight := torch.flight()
		if flight != null and flight.tilt != 0.0:
			# Lying down it is as high as it was wide.
			height = lerpf(height, radius * 2.0, clampf(absf(sin(flight.tilt)), 0.0, 1.0))
		var strength := clampf(torch.age / GROWS, 0.25, 1.0)
		if torch.is_alive():
			strength *= clampf(torch.left / DIES_DOWN, 0.3, 1.0)
		tongues = _add_flames(tongues, torch, feet, height, radius, strength)
		if glows < MOST_FLAMES:
			var wide: float = (height * 0.7 + radius) * strength
			_glow.set_instance_transform(glows, Transform3D(
				Basis.from_scale(Vector3.ONE * wide), feet + Vector3.UP * height * 0.55))
			_glow.set_instance_custom_data(glows, Color(torch.variation, 0.0, 0.0, 0.0))
			glows += 1
		torch.puff_left -= delta
		if torch.puff_left <= 0.0:
			torch.puff_left = puff_interval * randf_range(0.7, 1.3)
			unit_manager.shots.smolder(
				feet + Vector3(randf_range(-radius, radius), height, randf_range(-radius, radius)),
				sqrt(height) * 0.2 * strength)
	_flames.visible_instance_count = tongues
	_glow.visible_instance_count = glows


func _follow(torch: Torch, at: Vector3, delta: float) -> void:
	if torch.drawn_at != Vector3.INF and delta > 0.0:
		var speed := (at - torch.drawn_at) / delta
		var trail := (Vector2(-speed.x, -speed.z) * TRAILS).limit_length(MOST_TRAIL)
		torch.trail = torch.trail.lerp(trail, minf(delta * 6.0, 1.0))
	torch.drawn_at = at


## The ground under it, or higher while it is thrown.
func _feet_of(torch: Torch, at: Vector3) -> Vector3:
	var result := at
	if torch.native != null:
		result += torch.native.velocity * torch.native.waited
		result.y = torch.native.floor_height
	else:
		result = torch.unit.shown_at(at)
	if torch.flight() != null:
		result.y += torch.flight().height
	return result


## Some small tongues all around it, and a large one on top. Returns how many there are now.
func _add_flames(
		count_before: int, torch: Torch, feet: Vector3, height: float, radius: float,
		strength: float) -> int:
	var around := 2 if _torches.size() > CROWD else clampi(roundi(3.0 + radius * 7.0), 4, 12)
	var result := count_before
	for i: int in range(around + 1):
		if result >= MOST_FLAMES:
			break
		var luck := fposmod(torch.variation * 7.31 + i * 0.618, 1.0)
		var is_top := i == around
		var turn := TAU * (torch.variation + float(i) / around)
		var out := Vector3.ZERO if is_top else Vector3(cos(turn), 0.0, sin(turn)) * radius * 0.65
		var up := height * (0.7 if is_top else 0.05 + 0.6 * luck)
		var tall := height * (0.7 if is_top else 0.3 + 0.25 * luck) * strength
		var wide := (minf(radius, 0.5) * 0.2 + height * 0.05) * (1.6 if is_top else 1.0) * strength
		_flames.set_instance_transform(result, Transform3D(Basis.from_scale(
			Vector3(wide / Fire.FLAME_RADIUS, tall / Fire.FLAME_HEIGHT, wide / Fire.FLAME_RADIUS)
		), feet + out + Vector3.UP * up))
		_flames.set_instance_custom_data(
			result, Color(luck, torch.trail.x / wide, torch.trail.y / wide, 0.0))
		result += 1
	return result


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

## For each its number, its place in its squad or -1, and the seconds left.
func save(links: SaveLinks) -> Array[Array]:
	var result: Array[Array] = []
	for torch: Torch in _torches.values():
		if torch.is_alive():
			result.append([
				links.number_of(torch.native if torch.native != null else torch.unit),
				torch.unit.squad.members.find(torch.member) if torch.member != null else -1,
				torch.left,
			])
	return result


func restore(saved: Array, links: SaveLinks) -> void:
	for row: Array in saved:
		var unit := links.unit(row[0])
		var native := links.native(row[0])
		if unit == null and native == null:
			continue
		var member: Squad.Member = unit.squad.members[row[1]] if row[1] >= 0 else null
		_light(native, unit, member, row[2]).age = GROWS
