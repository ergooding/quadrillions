## HordeManager — owns the horde simulation, rendering, and wave lifecycle.
## Created by main.gd and added as a scene child (NOT an autoload).
## Depends on: NavManager (autoload), BuildGrid (autoload), Economy (autoload).
class_name HordeManager
extends Node

# ---------------------------------------------------------------------------
# Signals
# ---------------------------------------------------------------------------

## Re-exported wave signals for main.gd / HUD convenience.
signal wave_started(index: int, size: int)
signal all_waves_completed

## Emitted when the Town Hall is destroyed. Phase 3 uses this for defeat UI.
signal core_destroyed

## Emitted each time a unit's HP reaches zero. Used by HUD kill counter.
signal unit_killed
## The same with who it was, before it is gone. Not for buildings.
signal native_fell(unit: HordeUnit)

## Emitted with what a kill yielded, as resource id -> amount.
signal unit_looted(position: Vector3, loot: Dictionary)

## Emitted when a hit or an explosion may set fire to the ground. chance is from 0 to 1.
signal ignited(position: Vector3, radius: float, chance: float, by_player: bool)

## Emitted when the ground around a spot burns for so many seconds.
signal scorched(position: Vector3, radius: float, seconds: float)

## Emitted when something has gone off, to be drawn.
signal burst(position: Vector3, radius: float, color: Color)
## A blow so hard that the ground shakes.
signal struck_hard(position: Vector3, look: ImpactLook)
## The same for an explosion that throws things.
signal exploded(position: Vector3, push: Push, color: Color)

# ---------------------------------------------------------------------------
# Constants
# ---------------------------------------------------------------------------

## Hard cap on units alive at once, across all types.
const MAX_UNITS: int = 5000

## How far in_cone looks at a time, in cells.
const CONE_STEP: float = 1.0

## Up to this many enemies are all moved in every physics frame. With more, they take turns:
## with twice as many each moves every other frame, and so on. In between they are drawn
## further on, so that it doesn't show.
const MOVED_AT_ONCE: int = 600

## Every enemy checks only every so many frames whether somebody is near that it leaves its way for,
## and the like.
const FRAMES_PER_LOOK: int = 8

## Enemies that are higher or further off the screen than this don't show, nor do their shadows.
const TALLEST: float = 8.0
const OFF_SCREEN: float = 8.0

## Slower than this, in cells per second, an enemy stands.
const STANDING_SPEED: float = 0.15

## Cells along each side of a square that everybody is sorted into, and how far beside it one
## that is hit there may be.
const SQUARE: int = 4
const BESIDE: float = 2.0

## How quickly units close up or spread out around buildings, in units/second.
const SPREAD_SPEED: float = 2.0

## Frames between two looks at who has room where they fight, how many cells away they find some,
## and how far from whom they attack they still wait for it.
const FRAMES_PER_SETTLING: int = 10
const ROOM_RINGS: int = 11
const WAITS_WITHIN: float = 16.0
## The share of their damage to a building that those do who press on from behind.
const PRESSES: float = 0.7
## They do so in one blow for every so many, because there are thousands of them.
const BLOWS_IN_ONE: int = 3
## Seconds that somebody stands in line behind them, and for how long they then go on anyway, so
## that nobody can wait for each other forever.
const LINE_PATIENCE: float = 30.0
const LINE_BREAK: float = 2.0

## A unit being fought gets away once it is this much further off than it had to
## be to start the fight.
const LET_GO_FACTOR: float = 1.25

## For those that prefer other buildings, walls are this much further away than they are.
const WALLS_LAST: float = 1000.0

## One attacker who doesn't break walls can't take more from a wall than down to this share of its
## health. Two can, if both have hit it within so many seconds. The hits are kept on the wall.
const WALL_HOLDS: float = 0.1
const TOGETHER: float = 4.0
const WALL_HITS: StringName = &"wall_hits"
## From so many on that die in one tick, the list of the living is made anew.
const MANY_DEAD: int = 40
## Shields that stop at least this share of a shot glint.
const SHOWN_COVER: float = 0.3

## How fast large ones turn to whom they attack, in radians per second, and how close below them that
## one may be until they don't.
const TURNS: float = 2.5
const BELOW: float = 0.3
## The share of the time between two blows that they take for the first one at a building.
const FIRST_SWING: float = 0.5
## How high up somebody a blow lands, as a share of the height, unless the data file says.
const BLOW_HEIGHT: float = 0.6

## How fast somebody who is dragged is lifted off the ground.
const MOST_REACTIONS: int = 40
## Of them, in a tick.
const MOST_REACTIONS_SHOWN: int = 6
## Seconds until an explosion shows again in the same place.
const EXPLODES_AGAIN: float = 0.4
const PULL_LIFT: float = 4.0

## No more of the dead than this fly around and lie there. The oldest go first.
const MOST_BODIES: int = 250
## How often those who fly kick, in steps per second.
const KICKS: float = 3.0

# ---------------------------------------------------------------------------
# Runtime state
# ---------------------------------------------------------------------------

## Live unit data array. Dead units are compacted out each frame.
var units: Array[HordeUnit] = []
## Those of them whose every step is heard.
var giants: Array[HordeUnit] = []
## Health, when they were unhurt, of all that were killed so far.
var felled: float = 0.0

## Shows how they die, and what falls off the largest before.
var deaths := Deaths.new()
## The dead who are still flying, falling or lying there, once deaths is done with them. They are
## only drawn.
var _bodies: Array[HordeUnit] = []
## Organic material from bonuses that wasn't paid out yet, less than one.
var _loot_rest: Dictionary = {}   # resource id -> less than one whole, which waits for the next kill
## How many natives have died since the last tithe. See Creed.
var _since_tithe: int = 0
## True for those that a shot through several hits after the first.
var _is_along: bool = false
## What the ground around the player's buildings does to them.
var _hard_ground: HardGround = null
## Who is on fire. It says so itself, once it is there.
var burning: BurningBodies = null
## Reactions that wait for the end of the tick, each as [Reaction, where, KillCount]. See Reaction.
var _reacting: Array[Array] = []
## Knows where the player can build. Set by main.gd.
var build_area: BuildArea = null

## Where each enemy type flows. Made again in the background once buildings have
## changed; until that is done, enemies follow the old field around the new walls.
var _fields: Dictionary = {}   # EnemyData -> FlowField
var _grounds: Dictionary = {}   # EnemyData -> FlowGround
var _fields_outdated: bool = true
## The fields being made, and the background task that makes them, or -1.
var _new_fields: Array[FlowField] = []
var _new_types: Array[EnemyData] = []
var _task: int = -1
## The enemy types that need a field: the ones in the next wave, and all that have come.
var _needed: Dictionary = {}   # EnemyData -> true
## How many enemies come from where, in the wave that is on its way or else the next one.
var _crowds: Array[Dictionary] = []
## The cells of all buildings that stand in the way, as Swarm.settle needs them, and for each the
## number of its building, below 0 for walls.
var _building_cells := PackedInt32Array()
var _building_ids := PackedInt32Array()
var _walls_outdated: bool = true
## True if buildings have changed since that task started.
## Set when the player lowered something, and for fields that are made after that.
var _way_opened: bool = false
var _new_fields_open: bool = false
var _walls_differ: bool = false

## Turn this off to have new fields at once, so that a scripted run always goes the same.
var flows_in_background: bool = true

## Draws each enemy type, created when the type first spawns.
var _models: Dictionary = {}   # EnemyData -> PoseModel

## Finds enemies near a spot. Up to date in every physics frame before others use it.
var index := EnemyIndex.new()
## Does for everybody what each does by itself, in C++.
var swarm: Swarm = index.swarm
## The number of every type that has come, in the order in which they did.
var _kinds: Dictionary = {}   # EnemyData -> int
## Seconds that passed in the game for those who idle, and when it looked last.
var _clock: float = 0.0
var _looked_at: float = 0.0

## Whether something has moved since the last picture.
var _undrawn: bool = false
var _frame: int = 0

## Whether anybody with a ShieldAbility has come, and the widest one.
var _has_shields: bool = false
var _widest_shield: float = 0.0


## Who leaves the way to attack a unit.
var _holding := Holding.new()

## The waves for this run. Set by main.gd before add_child.
var wave_plan: WavePlan = null
## Whether the player can call waves early. Set by main.gd before add_child.
var can_call_waves: bool = false
## See RunSetup.guards.
var guards: float = 1.0

## Set by main.gd. Knows the player's units, for enemies that hurt several at once.
var unit_manager: UnitManager = null
## Draws the shots of enemies. Set by main.gd.
var shots: Shots = null:
	set(value):
		shots = value
		deaths.shots = value

## What sprays out of whoever is hit, and lies on the ground then. Set by main.gd before add_child.
var fluids: Fluids = null

## Where the crowd darkens the ground and each other, or null.
var crowd_shade: CrowdShade = null

## The map being played. Set by main.gd before add_child.
var map: MapData = null

## The buildings of the natives, a child node.
var native_buildings: NativeBuildings = null

## Says what is on screen, because only that is drawn. Set by main.gd before add_child.
var camera_rig: CameraRig = null

## Knows what the player sees. Set by main.gd. Nobody shoots or shows where it sees nothing.
var vision: Vision = null

## Writes down every hit. Set by main.gd, or null.
var recorder: FightRecorder = null
## True while fire is what hurts somebody.
var _is_fire: bool = false
## Hears the fights, or null. Set by main.gd, like the recorder once everything else is there.
var sounds: BattleSound = null
## The type of whoever hurts the player's side now. Set right before a native does.
var attacker: EntityData = null
## The instance id of that one, to tell one attacker from several.
var attacker_id: int = 0
## Seconds that the fight has gone on.
var _time: float = 0.0

## WaveSpawner child node.
var _spawner: WaveSpawner = null

## Whether the core has already been destroyed (prevent double-emit).
var _core_dead: bool = false


# ---------------------------------------------------------------------------
# Lifecycle
# ---------------------------------------------------------------------------

func _ready() -> void:
	swarm.set_numbers(BuildGrid.GRID_SIZE, {
		"square": SQUARE, "every": FRAMES_PER_LOOK, "beside": BESIDE,
		"cliff_rise": AttackAbility.CLIFF_RISE, "spread_speed": SPREAD_SPEED,
		"standing": STANDING_SPEED, "idle_time": PoseModel.IDLE_TIME,
		"at_rest": PoseModel.AT_REST, "longest_swing": PoseModel.LONGEST_SWING,
		"rings": ROOM_RINGS, "line_patience": LINE_PATIENCE, "line_break": LINE_BREAK,
	})
	swarm.set_cliffs(Terrain.cells_that_stop_shots())
	_hard_ground = HardGround.new(self)
	native_buildings = NativeBuildings.new()
	native_buildings.name = "NativeBuildings"
	native_buildings.horde_manager = self
	native_buildings.map = map
	native_buildings.guards = guards
	add_child(native_buildings)
	_build_spawner()
	deaths.fluids = fluids
	deaths.take_back = _take_back
	deaths.blew_up.connect(exploded.emit)
	add_child(deaths)
	_make_grounds()
	_need_types_of(wave_plan.wave(0))
	_crowds = _spawner.crowds_of(wave_plan.wave(0))
	BuildGrid.buildings_changed.connect(_on_layout_changed)
	BuildGrid.stands_changed.connect(_on_layout_changed)
	BuildGrid.building_upgraded.connect(
		func(_building: Node3D, _old: BuildingData, _data: BuildingData) -> void: _on_layout_changed())
	Progress.changed.connect(_on_layout_changed)   # something may have become stronger
	Terrain.opened.connect(_on_opened)
	Terrain.reshaped.connect(func(_area: Rect2i) -> void: _on_layout_changed())

	# Track Town Hall destruction.
	BuildGrid.building_destroyed.connect(_on_building_destroyed)
	BuildGrid.building_settled.connect(_on_building_settled)
	BuildGrid.buildings_lowered.connect(_on_buildings_lowered)


## The camera can go anywhere while time stands still, so everybody has to be there.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED and vision != null:
		_draw_units(true)


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_group_task_completion(_task)


func _physics_process(delta: float) -> void:
	_frame += 1
	_time += delta
	var at := Telemetry.now()
	_refresh_fields()
	at = Telemetry.lap(&"HordeManager/fields", at)
	if not units.is_empty():
		_update_units(delta)
		_hard_ground.update(_frame, delta)
	_let_react()
	if not units.is_empty():
		at = Telemetry.lap(&"HordeManager/moving and fighting", at)
		_compact_dead_units()
	_update_bodies(delta)
	deaths.update(delta)
	at = Telemetry.lap(&"HordeManager/the dead", at)
	index.fill(native_buildings.standing)
	at = Telemetry.lap(&"HordeManager/index", at)
	_undrawn = true


## Once per picture, however many ticks it catches up on.
func _process(_delta: float) -> void:
	if _undrawn:
		_undrawn = false
		var at := Telemetry.now()
		_draw_units()
		Telemetry.lap(&"HordeManager/drawing", at)


# ---------------------------------------------------------------------------
# Wave spawner construction
# ---------------------------------------------------------------------------

func _build_spawner() -> void:
	_spawner = WaveSpawner.new()
	_spawner.name = "WaveSpawner"
	_spawner.plan = wave_plan
	_spawner.can_call = can_call_waves
	_spawner.map = map
	_spawner.native_buildings = native_buildings
	_spawner.has_room = func() -> bool: return units.size() < MAX_UNITS
	add_child(_spawner)
	_spawner.spawn_unit.connect(func(data: EnemyData, at: Vector3) -> void:
		if spawn(data, at):
			units.back().loot_strength = _spawner.current_wave().strength())
	_spawner.wave_started.connect(_on_wave_started)
	_spawner.all_waves_completed.connect(_on_all_waves_completed)


# ---------------------------------------------------------------------------
# Unit spawn
# ---------------------------------------------------------------------------

## Add an enemy of a type that enemy_types lists, or of any type if it lives in a territory.
## Returns false if the map is full.
func spawn(data: EnemyData, spawn_pos: Vector3, territory: Territory = null) -> bool:
	if units.size() >= MAX_UNITS:
		return false
	var move := MoveAbility.of(data)
	var attack := AttackAbility.of(data)
	if move == null or attack == null:
		push_error("HordeManager: %s needs a MoveAbility and an AttackAbility" % data.id)
		return false

	_get_ready_for(data)
	var u := HordeUnit.new()
	u.data = data
	u.kind = _kinds[data]
	u.position = spawn_pos
	u.lane = randf()
	u.spill = randf()
	# Any number that differs between them will do.
	u.size = 1.0 + data.variety * (fposmod(u.lane * 97.0, 1.0) * 2.0 - 1.0)
	u.speed = move.pick_speed()
	u.weapon = Weapon.new(attack)
	u.hp = data.max_health
	u.state = HordeUnit.State.MOVING

	# Per-unit lateral offset: small random XZ jitter so units spread out.
	u.preferred_offset = Vector3(
		randf_range(-0.5, 0.5),
		0.0,
		randf_range(-0.5, 0.5)
	)
	u.lateral_offset = u.preferred_offset
	u.wanted_offset = u.preferred_offset
	u.mend_left = randf() * 2.0
	u.floor_height = Terrain.height_at(spawn_pos)
	units.append(u)
	swarm.add(u)
	_note_giant(u)
	if territory != null:
		u.territory = territory
		u.post = spawn_pos
		u.mover = Mover.new(move)
		u.mover.speed = u.speed
		u.think_left = randf() * Territories.THINK_INTERVAL
		territory.natives.append(u)
		return true
	if not _needed.has(data):
		_needed[data] = true
		_fields_outdated = true   # it waits until its field is ready
	return true


## Make what the first of a type needs.
func _get_ready_for(data: EnemyData) -> void:
	if _models.has(data):
		return
	_models[data] = PoseModel.new(data, crowd_shade)
	add_child(_models[data])
	deaths.prepare(data, _models[data])
	data.look_up_parts()
	_kinds[data] = _kinds.size()
	swarm.set_look(_kinds[data], (_models[data] as PoseModel).described())
	if data.shields:
		_has_shields = true
		_widest_shield = maxf(_widest_shield, ShieldAbility.of(data).radius)


## Giants are few, and everybody hears where they walk.
func _note_giant(u: HordeUnit) -> void:
	if u.data.sound != null and u.data.sound.is_always_heard:
		giants.append(u)


## Take all enemies off the map, without loot.
func clear_units() -> void:
	for u: HordeUnit in units:
		u.state = HordeUnit.State.DEAD
		u.unit_target = null
		u.flight = null
	_compact_dead_units()
	_bodies.clear()
	deaths.clear()
	fluids.core.clear()
	_draw_units(true)


# ---------------------------------------------------------------------------
# Flow
# ---------------------------------------------------------------------------

## The enemy types that can appear in this run.
func enemy_types() -> Array[EnemyData]:
	var result: Array[EnemyData] = []
	result.assign(_grounds.keys())
	return result


## The ground as an enemy type experiences it in this run.
func ground_for(data: EnemyData) -> FlowGround:
	return _grounds[data]


## Work out how each type experiences the ground, all at once.
func _make_grounds() -> void:
	var types := wave_plan.enemy_types()
	var grounds: Array[FlowGround] = []
	grounds.resize(types.size())
	var task := WorkerThreadPool.add_group_task(func(i: int) -> void:
		grounds[i] = FlowGround.create(map, types[i], map.run_seed), types.size())
	WorkerThreadPool.wait_for_group_task_completion(task)
	for i: int in range(types.size()):
		_grounds[types[i]] = grounds[i]


func _need_types_of(wave: WaveData) -> void:
	for data: EnemyData in wave.enemy_types():
		var crew := CrewAbility.of(data)
		for needed: EnemyData in [data, crew.enemy if crew != null else data]:
			if not _needed.has(needed):
				_needed[needed] = true
				_fields_outdated = true


## BuildGrid reports a changed layout right after this.
func _on_opened(cells: Array[Vector2i]) -> void:
	for data: EnemyData in _grounds:
		_grounds[data] = _grounds[data].with_changed(map, cells)


func _on_layout_changed() -> void:
	_walls_outdated = true
	_fields_outdated = true


## Take over the fields that are done, and start on new ones if buildings have changed.
func _refresh_fields() -> void:
	_need_types_of(_spawner.current_wave())
	if _task >= 0 and (WorkerThreadPool.is_group_task_completed(_task) or (
		_fields.is_empty() and not units.is_empty()
	)):
		WorkerThreadPool.wait_for_group_task_completion(_task)
		_task = -1
		_take_over_fields()
		# More may have changed meanwhile.
		_fields_outdated = _fields_outdated or _walls_differ
	if not _fields_outdated:
		return
	var layout := FlowLayout.create()
	for field: FlowField in _fields.values():
		field.see_walls(layout)
	if _task >= 0:
		_walls_differ = true
		_fields_outdated = false
		return
	_fields_outdated = false
	_walls_differ = false
	_new_fields_open = _way_opened
	_way_opened = false
	_new_types.assign(_needed.keys())
	_new_fields = []
	_new_fields.resize(_new_types.size())
	var grounds: Array[FlowGround] = []
	for data: EnemyData in _new_types:
		grounds.append(_grounds[data])
	_task = WorkerThreadPool.add_group_task(
		_make_field.bind(grounds, layout, _crowds, _new_fields), _new_types.size(), -1, true
	)
	if not flows_in_background:
		WorkerThreadPool.wait_for_group_task_completion(_task)
		_task = -1
		_take_over_fields()


func _take_over_fields() -> void:
	for i: int in range(_new_types.size()):
		_fields[_new_types[i]] = _new_fields[i]
	if _new_fields_open:
		_leave_buildings(func(building: Node3D) -> bool:
			return BuildGrid.is_spared(building))


## Runs in the background, so it only touches what it is given.
static func _make_field(
		i: int, grounds: Array[FlowGround], layout: FlowLayout, crowds: Array[Dictionary],
		result: Array[FlowField]) -> void:
	var at := Telemetry.now()
	result[i] = FlowField.new(grounds[i], layout, crowds)
	Telemetry.note("flow field, in the background", at)


# ---------------------------------------------------------------------------
# Unit update loop
# ---------------------------------------------------------------------------

func _update_units(delta: float) -> void:
	var turns := 1 + units.size() / MOVED_AT_ONCE
	_holding.count(swarm, unit_manager.units, delta)
	var has_field := PackedByteArray()
	for data: EnemyData in _kinds:
		has_field.append(1 if _fields.has(data) else 0)
	var todo := swarm.step(
		delta, _frame, turns, has_field, not _holding.is_empty(), Terrain.shown_heights())
	for u: HordeUnit in todo[5]:
		_look_at_poisoned(u)
	for i: int in todo[0]:
		_update_special(units[i], i, turns, delta)
	for u: HordeUnit in todo[1]:
		u.flight = null
		u.braced = Flight.BRACED
	# Whoever comes later may have been thrown or killed by those before.
	for u: HordeUnit in todo[2]:
		if u.state == HordeUnit.State.ATTACKING and u.flight == null:
			_update_attacking(u)
	for u: HordeUnit in todo[3]:
		if u.state == HordeUnit.State.MOVING and u.flight == null:
			_shoot_on_the_way(u)
	for u: HordeUnit in todo[4]:
		_holding.send(u)
	for data: EnemyData in _kinds:
		if _fields.has(data):
			_move(_kinds[data], _fields[data])
	if _frame % FRAMES_PER_SETTLING == 0:
		_settle()


## Give those who stand and fight room of their own, and have the others wait behind them. The
## player's units fill the ground as well. Where somebody walks past, nobody is in the way.
func _settle() -> void:
	var fighters: Array[HordeUnit] = []
	swarm.after_units(fighters)
	for u: HordeUnit in fighters:
		if u.unit_target != null and u.unit_target.is_alive():
			u.foe_at = u.unit_target.nearest_spot(u.drawn_position())
	if _walls_outdated:
		_walls_outdated = false
		_building_cells.clear()
		_building_ids.clear()
		var ids: Dictionary = {}   # Node3D -> its number
		for cell: Vector2i in BuildGrid.occupied_cells():
			var building := BuildGrid.get_building(cell)
			if building == null or BuildGrid.is_lowered(building):
				continue
			if not ids.has(building):
				var is_wall := (building.get_meta("building_data") as BuildingData).is_wall()
				ids[building] = (ids.size() + 1) * (-1 if is_wall else 1)
			_building_cells.append(cell.y * BuildGrid.GRID_SIZE + cell.x)
			_building_ids.append(ids[building])
	var stands := PackedInt32Array()
	for unit: PlayerUnit in BuildGrid.stands():
		for cell: Vector2i in BuildGrid.stands()[unit]:
			stands.append(cell.y * BuildGrid.GRID_SIZE + cell.x)
	var units_at := PackedVector3Array()
	var units_crowd := PackedFloat32Array()
	for unit: PlayerUnit in unit_manager.units:
		if unit.is_alive() and unit.squad == null and unit.flight == null and not unit.mover.is_walking():
			var armor := ArmorAbility.of(unit.data)
			units_at.append(unit.position)
			units_crowd.append(1.0 / maxi(armor.shares if armor != null else 1, 1))
	for u: HordeUnit in swarm.settle(
		BuildGrid.closed_ground, _building_cells, _building_ids, stands, units_at, units_crowd
	):
		var cell := Vector2i(u.foe_cell % BuildGrid.GRID_SIZE, u.foe_cell / BuildGrid.GRID_SIZE)
		var wall := BuildGrid.get_building(cell)
		if wall != null:
			u.attack_target = wall


## One whose poison is over, or has killed it.
func _look_at_poisoned(u: HordeUnit) -> void:
	var is_dead := u.hp <= 0.0
	_note_poison(u, is_dead)
	if is_dead:
		_count_kill(u, u.poisoned_by)
		var blow := Blow.new(Blow.Cause.HIT, u.facing)
		_die(u, true, blow, 1.0)
	u.poisoned_by = null


## Tell the recorder what poison did to one, all at once.
func _note_poison(u: HordeUnit, has_killed: bool = false) -> void:
	if u.poison_dealt > 0.0 and recorder != null:
		recorder.dealt(u.poisoned_by, u.data, u.poison_dealt, has_killed, u.position)
	u.poison_dealt = 0.0


## One who is afraid, goes for a unit or fights one, lives in a territory or
## mends others. Swarm.step has done nothing for it.
func _update_special(u: HordeUnit, i: int, turns: int, delta: float) -> void:
	if u.flight != null:
		return
	if u.braced > 0.0:
		u.braced -= delta
	var time := delta * u.pace()
	if u.afraid_for > 0.0:
		_run_off(u, time)
	else:
		_update_one(u, i, turns, time)


func _update_one(u: HordeUnit, i: int, turns: int, delta: float) -> void:
	if u.state == HordeUnit.State.MOVING:
		u.stray_wait -= delta
		if u.goes_for != null:
			if _holding.walk(u, delta):
				engage(u, u.goes_for)
		elif u.territory == null and _fields.has(u.data):
			if (_frame + i) % FRAMES_PER_LOOK == 0 and not _holding.is_empty():
				_holding.send(u)
			u.waited += delta
			if (_frame + i) % turns == 0:
				swarm.add_mover(u)
	elif u.state == HordeUnit.State.ATTACKING:
		u.weapon.tick(delta)
		_update_attacking(u)
	if (_frame + i) % FRAMES_PER_LOOK == 0:
		# Those of a wave look for themselves whenever they move.
		if u.territory != null:
			u.wanted_offset = u.preferred_offset if _has_room(u) else Vector3.ZERO
		if u.state == HordeUnit.State.ATTACKING:
			u.floor_height = Terrain.height_at(u.position + u.lateral_offset)
	if u.data.mends or u.data.shoots:
		_use_parts(u, delta)


## Away from whatever frightened it, as far as nothing is in its way. Then it goes on by the
## flow from where it got to.
func _run_off(u: HordeUnit, delta: float) -> void:
	var way := u.position - u.afraid_of
	way.y = 0.0
	way = way.normalized()
	var to := u.position + way * u.speed * delta
	var ahead := BuildGrid.world_to_cell(to + way * FlowField.MARGIN)
	if not BuildGrid.contains(ahead) or not BuildGrid.is_free(ahead) or (
		Terrain.map.is_closed(ahead) or BuildGrid.stand_at(ahead) != null
	):
		u.velocity = Vector3.ZERO
		return
	u.velocity = way * u.speed
	u.facing = way
	u.walked += u.speed * delta
	u.position = to
	u.floor_height = Terrain.height_at(to + u.lateral_offset)


## Move natives of one type along their way, or have them attack the building that closes it.
func _move(kind: int, field: FlowField) -> void:
	var held := field.move(swarm, kind)
	var closer: Array[HordeUnit] = []
	for u: HordeUnit in held:
		var building := BuildGrid.get_building(held[u])
		var stander := BuildGrid.stand_at(held[u])
		if building != null and BuildGrid.is_lowered(building):
			building = null
		if u.has_no_room:
			u.has_no_room = building != null
			if building != null:
				_enter_attack(u, building)   # from behind those who are there
			u.waited = 0.0
		elif building == null and stander == null:
			u.waited = 0.0   # it fell a moment ago, and the field doesn't know yet
		elif building == null and stander.distance_to(u.position) <= u.weapon.ability.reach:
			u.waited = 0.0
			engage(u, stander, true)   # there is no other way
		elif building != null and (
			BuildGrid.distance_to_building(building, u.position) <= u.weapon.ability.reach
		):
			_enter_attack(u, building)
		else:
			closer.append(u)
	if not closer.is_empty():
		field.move_on(closer)


## True if one can be drawn at its preferred offset without cutting into a building, here and a
## little further on.
func _has_room(u: HordeUnit) -> bool:
	return not _fields.has(u.data) or (_fields[u.data] as FlowField).has_room(
		u.position, u.preferred_offset, u.facing, u.data.radius)


# ---------------------------------------------------------------------------
# Being thrown. This is the one thing that moves enemies apart from FlowField.move. It can't
# change their way for good: they go on from where they land, by the same field.
# ---------------------------------------------------------------------------

func _update_bodies(delta: float) -> void:
	if _bodies.is_empty():
		return
	var done := swarm.fly_dead(_bodies, delta, Terrain.shown_heights())
	for u: HordeUnit in done[0]:
		_splat(u, u.flight.way)   # an explosion killed it, and now it hits the ground
	if done[1]:
		_bodies = _bodies.filter(func(u: HordeUnit) -> bool:
			return u.flight.is_body_there() and (u.flight.is_flying() or not u.data.splats))


## What is left of one who dies. blow is the last hit, and lost the share of its health that it had
## lost before.
func _leave_body(u: HordeUnit, blow: Blow, lost: float) -> void:
	if deaths.add_native(u, blow, lost) or u.flight != null:
		return
	if u.data.splats:
		_splat(u, blow.way)
		return
	u.position = u.shown_position()   # it falls where it is seen
	u.backed = 0.0
	u.lateral_offset = Vector3.ZERO
	u.flight = Flight.fall(
		blow.way.rotated(Vector3.UP, randf_range(-0.3, 0.3)), u.data.height * u.size, u.data.weight,
		FlowField.MARGIN
	)


## One whom deaths had for a moment falls over now.
func _take_back(u: HordeUnit) -> void:
	u.is_dying = false
	_bodies.append(u)


func _splat(u: HordeUnit, way: Vector3) -> void:
	if u.is_seen:
		fluids.mark(u.drawn_position(), way, u.data.height * u.size, fluids.color_of(u.data))


## All the fluid that was left in one who died of a blow.
func _bleed_out(u: HordeUnit, blow: Blow, lost: float) -> void:
	if u.is_seen:
		fluids.kill(u.data, u.drawn_position(), u.data.height * u.size, blow, lost)
	else:
		fluids.leave(u.data, u.position, u.data.height * u.size)


# ---------------------------------------------------------------------------
# Special parts. None of them changes where an enemy goes, or the route preview would
# be wrong.
# ---------------------------------------------------------------------------

func _use_parts(u: HordeUnit, delta: float) -> void:
	if u.data.mends:
		u.mend_left -= delta
		if u.mend_left <= 0.0:
			_mend_around(u)
	# Those that fight from afar shoot on the way, at what is beside it.
	if u.data.shoots and u.state == HordeUnit.State.MOVING:
		u.weapon.tick(delta)
		if u.weapon.is_ready():
			_shoot_on_the_way(u)


func _shoot_on_the_way(u: HordeUnit) -> void:
	if not shoot(u):
		u.weapon.cooldown = 0.25   # look again soon


func _mend_around(u: HordeUnit) -> void:
	var mend := MendAbility.of(u.data)
	u.mend_left = mend.interval
	for other: HordeUnit in index.around(u.position, mend.radius):
		if other.position.distance_to(u.position) <= mend.radius:
			other.hp = minf(other.hp + mend.amount, other.data.max_health)


## Have a native, or a building of theirs, shoot at what is in reach: units first and then the
## nearest building, unless it prefers those. Returns false if there is nothing.
func shoot(shooter: HordeUnit) -> bool:
	var from := shooter.drawn_position()
	var height := Terrain.ground_height(from)
	attacker = shooter.data
	attacker_id = shooter.get_instance_id()
	var attack := shooter.weapon.ability
	var target := unit_manager.nearest_in_reach(
		attack, from, height, shooter.weapon.last_target)
	var building: Node3D = null
	if target == null or attack.prefers_buildings:
		building = building_in_reach(attack, from, height, shooter.weapon.last_target)
	if building != null:
		shooter.weapon.use_on(building)
		var spot := BuildGrid.closest_spot(building, from)
		if attack.is_lobbed:
			shots.launch_at(
				_muzzle_of(shooter, spot), spot, shooter.weapon.damage(), attack, shooter.data)
			return true
		shots.fire(_muzzle_of(shooter, spot), spot, attack, Vector3.ZERO, Shots.WALL_HEIGHT)
		_hit_or_splash(building, spot, shooter.weapon.damage(), attack)
	elif target != null:
		shooter.weapon.use_on(target)
		var spot := target.nearest_spot(from)
		if attack.is_lobbed:
			shots.launch_at(
				_muzzle_of(shooter, spot), spot, shooter.weapon.damage(), attack, shooter.data)
			return true
		shots.fire(_muzzle_of(shooter, spot), spot, attack)
		if attack.splash > 0.0:
			hit_player(spot, shooter.weapon.damage(), attack)
		else:
			unit_manager.damage(
				target, shooter.weapon.damage() * attack.force_on(target.data), spot,
				Blow.new(Blow.Cause.HIT, spot - from), attack.types)
	else:
		return false
	return true


func _hit_or_splash(building: Node3D, spot: Vector3, damage: float, attack: AttackAbility) -> void:
	if attack.splash > 0.0:
		hit_player(spot, damage, attack)
	else:
		hit_building(building, damage, attack.types)


## An attack of a native lands at a spot, and hurts what the player has there. Shots does this
## when a shell comes down.
func hit_player(at: Vector3, damage: float, attack: AttackAbility) -> void:
	for building: Node3D in BuildGrid.buildings_around(at, attack.splash):
		hit_building(building, damage, attack.types)
	if attack.push != null and attack.is_ranged():
		explode(at, attack.push, attack.shot_color)
	unit_manager.blast(at, attack.splash, damage, attack.types, attack)
	if attack.ignites > 0.0:
		ignited.emit(at, attack.splash, attack.ignites, false)


## The nearest of the player's buildings that an attack from a spot can hit, or null. One that
## prefers buildings takes walls last, and stays with the one that has the instance id last.
func building_in_reach(
		attack: AttackAbility, from: Vector3, height: float, last: int = 0) -> Node3D:
	var nearest: Node3D = null
	var nearest_distance := INF
	for building: Node3D in BuildGrid.buildings_around(from, attack.longest_reach(height)):
		if StallAbility.of(building.get_meta("building_data")) != null:
			continue   # they like it there
		var distance := BuildGrid.distance_to_building(building, from)
		if attack.prefers_buildings:
			if building.get_instance_id() == last:
				distance = -1.0
			elif BuildGrid.is_spared(building) or (
				(building.get_meta("building_data") as BuildingData).lure() == 0.0
			):
				distance += WALLS_LAST
		if distance < nearest_distance and attack.can_reach(
			from, height, BuildGrid.closest_spot(building, from)
		):
			nearest = building
			nearest_distance = distance
	return nearest


## Where a shot at a spot leaves a native.
func _muzzle_of(u: HordeUnit, at: Vector3) -> Vector3:
	var from := u.drawn_position()
	if u.is_building():
		return Terrain.lift(from) + Vector3.UP * u.data.height * 0.9
	if u.data.arm_height > 0.0:
		return (
			u.shown_position() + u.facing * u.data.arm_length * u.size
			+ Vector3.UP * (u.floor_height + u.data.arm_height * u.size))
	return Vector3(from.x, u.floor_height + u.data.height * 0.75, from.z) + from.direction_to(at) * u.data.radius


## Its weapon has ticked before. Those who attack a building come here only when they can strike,
## and every so many frames to look at it.
func _update_attacking(u: HordeUnit) -> void:
	if u.unit_target != null:
		_update_fighting(u)
		return

	if u.attack_target == null or not is_instance_valid(u.attack_target):
		# Target is gone (destroyed) — switch back to moving.
		_stop_attacking(u)
		return

	if u.has_no_room or u.is_moving_up:
		if BuildGrid.is_lowered(u.attack_target) or (
			BuildGrid.distance_to_building(u.attack_target, u.position) > WAITS_WITHIN
		):
			_stop_attacking(u)
		elif u.has_no_room and not u.is_moving_up and u.weapon.is_ready():
			_press_on(u)
		return

	if BuildGrid.is_walking(u.attack_target) and (
		BuildGrid.distance_to_building(u.attack_target, u.drawn_position())
		> u.data.unit_reach * LET_GO_FACTOR
	):
		_stop_attacking(u)   # it walked away
		return
	if not BuildGrid.is_walking(u.attack_target) and (
		BuildGrid.distance_to_building(u.attack_target, u.position)
		> u.weapon.ability.reach * LET_GO_FACTOR + 0.5
	):
		_stop_attacking(u)   # something moved it off
		return

	var spot := BuildGrid.closest_spot(u.attack_target, u.position)
	_turn_to(u, spot - u.position, FRAMES_PER_LOOK)
	if u.weapon.is_ready():
		u.weapon.use_on(u.attack_target)
		if _bursts_on_contact(u):
			_die(u, false)
			return
		attacker = u.data
		attacker_id = u.get_instance_id()
		var attack := u.weapon.ability
		if attack.is_ranged():
			shots.fire(_muzzle_of(u, spot), spot, attack, Vector3.ZERO, Shots.WALL_HEIGHT)
		elif sounds != null:
			sounds.struck(u, u.data, u.position)
		if attack.impact_look() != null:
			_show_impact(u, spot, (u.attack_target.get_meta("building_data") as BuildingData).made_of())
			if attack.impact != null:
				BuildingLook.of(u.attack_target).jolt(u.facing * attack.impact.jolt)
		var struck := u.attack_target
		var thorns := ThornsAbility.of(struck.get_meta("building_data"))
		_hit_or_splash(
			u.attack_target, spot,
			u.weapon.damage() * _charge_force(u) * attack.climb_force(_climb_to(u, u.attack_target)),
			attack)
		_heave(u, attack)
		# hit_building may have freed the node; guard below catches it next tick.
		if thorns != null and not attack.is_ranged():
			_prick(u, thorns, thorns.damage, -u.facing)


## A blow by hand that is heavy enough throws the player's units in front of whoever struck.
func _heave(u: HordeUnit, attack: AttackAbility) -> void:
	if attack.push != null and not attack.is_ranged():
		unit_manager.push(u.drawn_position(), attack.push, u.facing)


## One has struck something with thorns by hand.
func _prick(
		u: HordeUnit, thorns: ThornsAbility, damage: float, way: Vector3,
		count: KillCount = null) -> void:
	if damage > 0.0:
		damage_unit(u, damage, way, null, count, 0.0, ThornsAbility.TYPES)
	for element: Element in thorns.elements:
		var effect := element.of_near()
		if effect == null or u.state == HordeUnit.State.DEAD:
			continue
		if effect.stuns <= 0.0:
			affect(u, effect, u.position - way)
		elif u.can_be_shaken():
			shock(u, element, count)


## The spikes of a wall stun one for certain, and that jumps on if it does.
func shock(u: HordeUnit, element: Element, count: KillCount = null) -> void:
	var effect := element.of_near()
	u.stun(effect)
	if effect.is_electric and u.stunned_for > 0.0:
		react(Reaction.Trigger.STUNNED, u, count)
	if element.arcs:
		var tip := _spikes_beside(u)
		if tip != Vector3.INF:
			shots.bolt(PackedVector3Array([tip, _middle_of(u)]), element.color)
	leap(u, u.drawn_position(), 0.0, effect, element.color, count)


## Where on a wall with spikes next to one its shock comes from, height included, or INF.
func _spikes_beside(u: HordeUnit) -> Vector3:
	var at := u.shown_position()
	for way: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		var wall := BuildGrid.get_building(BuildGrid.world_to_cell(at + way))
		if wall != null and ThornsAbility.of(wall.get_meta("building_data")) != null:
			return Terrain.lift(BuildGrid.closest_spot(wall, at)) + Vector3.UP * Shots.WALL_HEIGHT
	return Vector3.INF


## Have one face what it attacks. The large ones take their time, because their whole body swings
## around with it (see EnemyData.arm_length), and don't turn for a unit that stands below them. frames is how
## many have passed since the last time.
func _turn_to(u: HordeUnit, way: Vector3, frames: int) -> void:
	if u.data.arm_length == 0.0:
		if way.length_squared() > 0.0001:
			u.facing = way.normalized()
	elif way.length() > (0.01 if u.unit_target == null else BELOW):
		var turn := u.facing.signed_angle_to(way, Vector3.UP)
		var most := TURNS * frames * get_physics_process_delta_time()
		u.facing = u.facing.rotated(Vector3.UP, clampf(turn, -most, most))


## Where one strikes something by hand at a spot. what is the material of that.
func _show_impact(u: HordeUnit, spot: Vector3, what: Substance) -> void:
	var look := u.weapon.ability.impact_look()
	if shots == null or not u.is_seen:
		return
	var high := u.data.arm_height if u.data.arm_height > 0.0 else u.data.height * BLOW_HEIGHT
	var at := Vector3(spot.x, u.floor_height + high * u.size, spot.z)
	shots.strike(at, u.facing, look, what, u.weapon.ability.impact_size())
	if look.shake > 0.0:
		struck_hard.emit(spot, look)


## The same where one of the player's strikes a local. way is where the blow goes, and most how high
## up the arm is that struck.
func show_blow(
		unit: HordeUnit, at: Vector3, way: Vector3, attack: AttackAbility, most: float = INF) -> void:
	if shots == null or not unit.is_seen:
		return
	way.y = 0.0
	at -= unit.facing * unit.backed
	at.y = minf(Terrain.ground_height(at) + unit.data.height * unit.size * BLOW_HEIGHT, most)
	shots.strike(at, way.normalized(), attack.impact_look(), unit.data.made_of(), attack.impact_size())


## One who waits for room at a building shoots over the others, or presses on from behind.
func _press_on(u: HordeUnit) -> void:
	var attack := u.weapon.ability
	var spot := BuildGrid.closest_spot(u.attack_target, u.position)
	if _bursts_on_contact(u) or attack.is_ranged() and not attack.can_reach(
		u.position, Terrain.ground_height(u.position), spot
	):
		return
	u.weapon.use_on(u.attack_target)
	attacker = u.data
	attacker_id = u.get_instance_id()
	if attack.is_ranged():
		shots.fire(_muzzle_of(u, spot), spot, attack, Vector3.ZERO, Shots.WALL_HEIGHT)
		_hit_or_splash(u.attack_target, spot, u.weapon.damage(), attack)
	else:
		u.weapon.cooldown *= BLOWS_IN_ONE
		hit_building(u.attack_target, u.weapon.damage() * PRESSES * BLOWS_IN_ONE, attack.types)


## How many times its damage a blow does after a charge. That ends it, and throws the units in
## front of whoever charged.
func _charge_force(u: HordeUnit) -> float:
	var charge := ChargeAbility.of(u.data)
	if charge == null or u.run < charge.run_up:
		return 1.0
	u.run = 0.0
	if charge.push != null:
		unit_manager.push(u.drawn_position(), charge.push, u.facing)
	return charge.blow


## Take health from a building, less what its armor stops. attacker does this. Alone it can't bring
## down a wall, unless it is one that breaks them.
func hit_building(building: Node3D, damage: float, types: PackedInt32Array) -> void:
	var data: BuildingData = building.get_meta("building_data")
	var taken := AttackAbility.damage_to(data, damage, types)
	var left := BuildGrid.get_health(building)
	if data.is_wall() and not _can_break(building):
		taken = clampf(left - BuildGrid.full_health_of(building) * WALL_HOLDS, 0.0, taken)
	if recorder != null and left > 0.0:
		recorder.took(attacker, data, minf(taken, left), taken >= left, building.position)
	if sounds != null and left > 0.0:
		sounds.building_hit(data, building.position)
	if data.fluids > 0 and left > 0.0:
		_bleed_building(building, data, taken, left)
	BuildGrid.damage_building(building, taken)


## The same for a building that has fluids, which are those that walk.
func _bleed_building(building: Node3D, data: BuildingData, taken: float, left: float) -> void:
	var full := BuildGrid.full_health_of(building)
	if taken < left:
		var out := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
		fluids.hurt(data, building.position + out * data.footprint.x * 0.5, data.height, out, taken / full)
		return
	var blow := Blow.new(Blow.Cause.BLAST)
	fluids.kill(data, building.position, data.height, blow, 1.0 - left / full)


## True if whoever attacks a wall now can bring it down: by itself, or because somebody else has hit
## it a moment ago.
func _can_break(wall: Node3D) -> bool:
	# Who hit it last, when that was, and when somebody else did before.
	var hits: Array = wall.get_meta(WALL_HITS, [attacker_id, _time, -INF])
	if hits[0] != attacker_id:
		hits[2] = hits[1]
		hits[0] = attacker_id
	hits[1] = _time
	wall.set_meta(WALL_HITS, hits)
	return _time - hits[2] <= TOGETHER or attacker == null or attacker.breaks_walls


func _bursts_on_contact(u: HordeUnit) -> bool:
	var ability := BurstAbility.of(u.data)
	return ability != null and ability.on_contact


## How much higher a building stands than the ground an enemy came from. Buildings flatten
## what is right beside them, so that looks a little further back.
func _climb_to(u: HordeUnit, building: Node3D) -> float:
	var back := u.position - u.facing * (Terrain.RING + 1.0)
	return Terrain.floor_height(building) - Terrain.ground_height(back)


## Leave the building it was attacking and head for the Town Hall again.
func _stop_attacking(u: HordeUnit) -> void:
	u.attack_target = null
	if u.unit_target == null:
		u.state = HordeUnit.State.MOVING


## Fight one of the player's units until it is dead or out of reach, and then
## carry on with whatever it was doing before.
func _update_fighting(u: HordeUnit) -> void:
	if not u.unit_target.is_alive() or (
		u.unit_target.distance_to(u.drawn_position()) > (
			WAITS_WITHIN if u.has_no_room or u.is_moving_up else u.data.unit_reach * LET_GO_FACTOR)
	):
		u.unit_target = null
		if u.attack_target == null:
			u.state = HordeUnit.State.MOVING
		return

	if u.has_no_room or u.is_moving_up:
		return
	var spot := u.unit_target.nearest_spot(u.drawn_position())
	var offset := spot - u.drawn_position()
	_turn_to(u, offset, 1)
	if u.weapon.is_ready():
		u.weapon.use_on(u.unit_target)
		if _bursts_on_contact(u):
			_die(u, false)
			return
		attacker = u.data
		attacker_id = u.get_instance_id()
		var attack := u.weapon.ability
		var rise := (
			Terrain.ground_height(spot) - Terrain.ground_height(u.position)
		)
		var foe := u.unit_target   # when it bursts, it throws this one away from it
		if attack.is_ranged():
			shots.fire(_muzzle_of(u, spot), spot, attack)
		elif sounds != null:
			sounds.struck(u, u.data, u.position)
		if attack.impact_look() != null:
			_show_impact(u, spot, foe.data.made_of())
		var force := _charge_force(u) * attack.force_on(foe.data)
		if attack.splash > 0.0:
			unit_manager.blast(
				spot, attack.splash, u.weapon.damage() * attack.climb_force(rise), attack.types, attack)
		else:
			unit_manager.damage(
				foe, u.weapon.damage() * force * attack.climb_force(rise), spot,
				Blow.new(Blow.Cause.HIT, spot - u.drawn_position()), attack.types)
		_heave(u, attack)
		var thorns := ThornsAbility.of(foe.data)
		if thorns != null and not attack.is_ranged():
			_prick(
				u, thorns, thorns.damage * Progress.factor(StatBonus.Stat.UNIT_DAMAGE),
				u.position - foe.position, foe.count)


func _enter_attack(u: HordeUnit, target: Node3D) -> void:
	if target == null or not is_instance_valid(target):
		return
	u.state = HordeUnit.State.ATTACKING
	u.velocity = Vector3.ZERO
	u.waited = 0.0
	u.attack_target = target
	# Attack on the first tick, but a large one swings first, so that one sees where the blow comes from.
	var swings := u.data.arm_length > 0.0 and not u.weapon.ability.is_ranged()
	u.weapon.cooldown = u.weapon.interval * FIRST_SWING if swings else 0.0


# ---------------------------------------------------------------------------
# Dead-unit compaction
# ---------------------------------------------------------------------------

func _compact_dead_units() -> void:
	var places := swarm.drop_dead()
	if places.is_empty():
		return
	giants = giants.filter(func(u: HordeUnit) -> bool: return u.state != HordeUnit.State.DEAD)
	for i: int in places:
		if units[i].flight != null and not units[i].is_dying:
			_bodies.append(units[i])
	if _bodies.size() > MOST_BODIES:
		_bodies = _bodies.slice(-MOST_BODIES)
	if places.size() > MANY_DEAD:
		units = units.filter(func(u: HordeUnit) -> bool: return u.state != HordeUnit.State.DEAD)
		return
	for i: int in range(places.size() - 1, -1, -1):
		units.remove_at(places[i])


# ---------------------------------------------------------------------------
# Drawing
# ---------------------------------------------------------------------------

## Only those on screen are drawn, unless everywhere.
func _draw_units(everywhere: bool = false) -> void:
	var area := (
		Rect2(0.0, 0.0, BuildGrid.GRID_SIZE, BuildGrid.GRID_SIZE).grow(OFF_SCREEN) if everywhere
		else camera_rig.area_in_view(TALLEST, OFF_SCREEN))
	var now := Time.get_ticks_msec() * 0.001
	if not get_tree().paused:
		_clock += now - _looked_at
	_looked_at = now
	deaths.in_view = area
	swarm.look(_bodies + deaths.natives(), area, vision.cells_in_sight(), _clock, now * KICKS)
	for data: EnemyData in _kinds:
		(_models[data] as PoseModel).draw(swarm, _kinds[data])


# ---------------------------------------------------------------------------
# Signal handlers
# ---------------------------------------------------------------------------

func _on_building_destroyed(_node: Node3D, data: BuildingData) -> void:
	if data.id == "town_hall" and not _core_dead:
		_core_dead = true
		core_destroyed.emit()


## A walking building stands again. Enemies treat it like any other from now on,
## so they only attack it if it closes their way.
func _on_building_settled(node: Node3D, _data: BuildingData, _cell: Vector2i) -> void:
	for u: HordeUnit in units:
		if u.attack_target == node and u.state != HordeUnit.State.DEAD:
			_stop_attacking(u)


## Whoever was breaking through a wall that is down now goes on. The others at the walls look for
## the way that may be open, once the fields know it.
func _on_buildings_lowered(buildings: Array[Node3D], are_down: bool) -> void:
	if not are_down:
		return
	_way_opened = true
	var down: Dictionary = {}
	for building: Node3D in buildings:
		down[building] = true
	_leave_buildings(func(building: Node3D) -> bool: return down.has(building))


## Have those who attack some of the buildings go on their way. If there is none, it leads them
## right back.
func _leave_buildings(which: Callable) -> void:
	for u: HordeUnit in units:
		if (
			u.state == HordeUnit.State.ATTACKING and u.unit_target == null
			and is_instance_valid(u.attack_target) and which.call(u.attack_target)
		):
			_stop_attacking(u)


func _on_wave_started(wave_index: int, size: int) -> void:
	# Gaps that are too narrow for this wave are gone around from now on.
	_crowds = _spawner.crowds_of(_spawner.current_wave())
	_fields_outdated = true
	wave_started.emit(wave_index, size)


func _on_all_waves_completed() -> void:
	all_waves_completed.emit()


# ---------------------------------------------------------------------------
# Public query
# ---------------------------------------------------------------------------

## Which way natives go at a spot, or zero if that isn't known.
func way_at(at: Vector3) -> Vector2:
	return Vector2.ZERO if _fields.is_empty() else (_fields.values()[0] as FlowField).way_at(at)


## False if walls or cliffs certainly separate two spots, because only one of them has
## an open way to the Town Hall. Much quicker than looking for a path that isn't there.
func may_connect(a: Vector3, b: Vector3) -> bool:
	if _fields.is_empty():
		return true
	var field: FlowField = _fields.values()[0]
	return field.is_open(a) == field.is_open(b)


## True once the Town Hall has fallen.
func is_core_dead() -> bool:
	return _core_dead


## True if nobody who came with a wave is alive. Those who stay in a territory don't count.
func all_units_dead() -> bool:
	return raider_count() == 0


## How many natives are on their way to the player.
func raider_count() -> int:
	var result := 0
	for unit: HordeUnit in units:
		if unit.territory == null:
			result += 1
	return result


## Everybody and everything of the natives that can be hurt, seen or not.
func all_natives() -> Array[HordeUnit]:
	var result := units.duplicate()
	result.append_array(native_buildings.standing)
	return result


## Have an enemy fight a building it has got to by itself. Those of a wave do so where the flow
## leads them.
func attack_building(enemy: HordeUnit, building: Node3D) -> void:
	_enter_attack(enemy, building)


## Returns the WaveSpawner child so external systems (HUD) can read wave state.
func get_wave_spawner() -> WaveSpawner:
	return _spawner


## Make an enemy turn on one of the player's units, unless it is already
## fighting one, or enough others fight a unit that closes the way. must_pass is for one that
## can't go around.
func engage(enemy: HordeUnit, unit: PlayerUnit, must_pass: bool = false) -> void:
	if enemy.is_building() or enemy.state == HordeUnit.State.DEAD or enemy.unit_target != null or enemy.flight != null or enemy.afraid_for > 0.0:
		return
	if not must_pass and not _holding.may_fight(enemy, unit):
		return
	_holding.add(enemy, unit)
	enemy.goes_for = null
	enemy.unit_target = unit
	if enemy.state == HordeUnit.State.MOVING:
		enemy.state = HordeUnit.State.ATTACKING
		enemy.velocity = Vector3.ZERO
		enemy.waited = 0.0
		enemy.weapon.cooldown = enemy.weapon.ability.interval * 0.5


## Make the enemies that a walking building touches stop and attack it, unless
## they are already fighting.
func engage_building(building: Node3D) -> void:
	for enemy: HordeUnit in units:
		if (
			enemy.state == HordeUnit.State.MOVING and enemy.flight == null
			and BuildGrid.distance_to_building(building, enemy.drawn_position()) <= enemy.data.unit_reach
		):
			_enter_attack(enemy, building)
			enemy.weapon.cooldown = enemy.weapon.ability.interval * 0.5


## Let an attack hit an enemy that is at a spot, and those around it if it does that.
## unit is null if the one that was shot at has died. TowerSystem and UnitManager do this
## through Weapon, and Shots when a shell lands. way is where the attack was going, for how
## those it kills fall. count is of whoever attacks, as in damage_unit. from is where they stand,
## for an attack that weakens with the distance, if that isn't where the shot came from.
func strike(
		unit: HordeUnit, at: Vector3, damage: float, attack: AttackAbility, way: Vector3,
		count: KillCount = null, from: Vector3 = Vector3.INF) -> void:
	if from == Vector3.INF:
		from = at - way
	var aimed_at := unit
	# Before anybody is hurt, so that the dead fly too.
	if attack.push != null:
		explode(at, attack.push, attack.shot_color)
	if attack.fades() or attack.splash > 0.0 and attack.may_miss():
		var first := _strike_fading(unit, at, damage, attack, way, count, from)
		if attack.may_miss():
			if first == null:
				return
			aimed_at = first
		unit = null
	elif attack.splash > 0.0:
		for other: HordeUnit in index.within(at, attack.splash):
			if other != unit and other.spot_towards(at).distance_to(at) <= attack.splash:
				# What explodes knocks everybody away from it.
				damage_unit(
					other, damage * attack.share_at(from, other.spot_towards(from), other.data),
					way if attack.push == null else other.drawn_position() - at, attack, count)
	if unit != null:
		damage_unit(
			unit, damage * attack.share_at(from, unit.spot_towards(from), unit.data),
			way, attack, count)
	for element: Element in attack.elements:
		var effect := element.of_hit()
		if effect != null and effect.jumps > 0 and not _is_along:
			var share := attack.share_at(from, at)
			_strike_on(
				aimed_at, at, damage * share * attack.imbued_every, effect, element.color, way, count)
	if attack.ignites > 0.0:
		ignited.emit(at, attack.splash, attack.ignites, true)


## A hit that jumps on begins with whom it was aimed at, or else with whoever is closest to there.
func _strike_on(
		unit: HordeUnit, at: Vector3, damage: float, effect: HitEffect, color: Color, way: Vector3,
		count: KillCount) -> void:
	if unit == null or unit.is_building():
		unit = _next_to(at, effect.jump_reach, [])
		if unit == null:
			return
	affect(unit, effect, unit.position - way)
	leap(unit, unit.drawn_position(), damage, effect, color, count)


## Jump on from one to others, each close to the last, and hurt them. damage is that of the hit.
func leap(
		unit: HordeUnit, from: Vector3, damage: float, effect: HitEffect, color: Color,
		count: KillCount = null) -> void:
	var touched: Array[HordeUnit] = [unit]
	var line := PackedVector3Array([_middle_of(unit)])
	var hurt := damage * effect.jump_share + effect.jump_damage
	var left := effect.jumps
	var free := roundi(Progress.creed.slowed_jumps)
	while left > 0:
		var next := _next_to(from, effect.jump_reach, touched)
		if next == null:
			break
		if free > 0 and next.slowed_for > 0.0:
			free -= 1
		else:
			left -= 1
		touched.append(next)
		line.append(_middle_of(next))
		var spot := next.drawn_position()
		damage_unit(next, hurt, spot - from, null, count)
		affect(next, effect, from)
		from = spot
	shots.bolt(line, color)


## Something is done to a native. If the faction has a Reaction for that and for what it suffers from,
## it comes at the end of the tick, because whoever calls this may be going through a crowd.
func react(trigger: Reaction.Trigger, unit: HordeUnit, count: KillCount = null) -> void:
	for reaction: Reaction in Progress.creed.reactions:
		if reaction.trigger != trigger or unit.is_building() or not _suffers(unit, reaction.state):
			continue
		_reacting.append([reaction, unit.drawn_position(), count])
		if reaction.uses_up:
			_end_state(unit, reaction.state)


func _suffers(unit: HordeUnit, state: Reaction.State) -> bool:
	match state:
		Reaction.State.BURNING:
			return burning != null and burning.is_burning(unit)
		Reaction.State.POISONED:
			return unit.poison_left > 0.0 or unit.stung_for > 0.0
	return unit.slowed_for > 0.0


func _end_state(unit: HordeUnit, state: Reaction.State) -> void:
	match state:
		Reaction.State.BURNING:
			burning.put_out(unit)
		Reaction.State.POISONED:
			unit.poison_left = 0.0
			unit.stung_for = 0.0
		Reaction.State.SLOWED:
			unit.slowed_for = 0.0


## One can set off others, which come with the next tick, and so does what is too much for this one.
func _let_react() -> void:
	if _reacting.is_empty():
		return
	var now := _reacting.slice(0, MOST_REACTIONS)
	_reacting = _reacting.slice(MOST_REACTIONS)
	var shown := 0
	for each: Array in now:
		var reaction: Reaction = each[0]
		var at: Vector3 = each[1]
		# Before anybody is hurt, so that the dead fly too.
		if reaction.push != null:
			push(at, reaction.push)
		if reaction.damage > 0.0:
			blast(at, reaction.radius, reaction.damage, reaction.types, each[2])
		if reaction.effect != null:
			for unit: HordeUnit in index.within(at, reaction.radius):
				affect(unit, reaction.effect, at, 0.0, each[2])
		if shown < MOST_REACTIONS_SHOWN:
			shown += 1
			if reaction.push != null and shots.may_leave(at, EXPLODES_AGAIN):
				exploded.emit(at, reaction.push, reaction.color)
			if reaction.leaves != null:
				shots.leave(at, reaction.radius, reaction.leaves)


## The native closest to a spot, apart from some, or null. Never a building.
func _next_to(at: Vector3, reach: float, without: Array[HordeUnit]) -> HordeUnit:
	for other: HordeUnit in index.closest(at, reach, without.size() + 1):
		if not other.is_building() and other not in without:
			return other
	return null


func _middle_of(unit: HordeUnit) -> Vector3:
	var result := unit.shown_position()
	result.y = unit.floor_height + unit.data.height * unit.size * 0.6
	return result


## The splash of an attack that gets weaker outwards and with everybody it hits. Whom it was aimed
## at comes first, and then whoever is closest to the middle. Whoever it misses takes nothing of its
## force. Returns the first one it hits, or null.
func _strike_fading(
		unit: HordeUnit, at: Vector3, damage: float, attack: AttackAbility, way: Vector3,
		count: KillCount, from: Vector3) -> HordeUnit:
	var hit: Array = []   # [distance, native]
	var most := attack.most_hit()
	# With some to spare for those it misses.
	var looked_at := most if not attack.may_miss() else mini(
		ceili(most / maxf(minf(attack.accuracy, attack.far_accuracy), 0.1)), MAX_UNITS)
	for other: HordeUnit in index.closest(at, attack.splash, looked_at):
		var distance := other.spot_towards(at).distance_to(at)
		if other != unit and distance <= attack.splash:
			hit.append([distance, other])
	hit.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	if unit != null:
		hit.push_front([0.0, unit])
	var first: HordeUnit = null
	var closer := 0
	for one: Array in hit:
		if closer >= most:
			break
		var other: HordeUnit = one[1]
		var spot := other.spot_towards(from)
		if attack.may_miss() and not other.is_building() and (
			randf() >= attack.chance_at(from, spot)
		):
			continue
		if first == null:
			first = other
		var share := attack.splash_share(one[0], closer)
		closer += 1
		damage_unit(
			other, damage * share * attack.share_at(from, spot, other.data),
			way if other == unit or attack.push == null else other.drawn_position() - at, attack,
			count)
	return first


## A shot from a muzzle past a spot hits everybody along its line. Returns where it ends.
func pierce(
		muzzle: Vector3, at: Vector3, damage: float, attack: AttackAbility,
		count: KillCount = null) -> Vector3:
	var from := Vector3(muzzle.x, 0.0, muzzle.z)
	var way := Vector3(at.x, 0.0, at.z) - from
	_is_along = false
	var end := from + way.normalized() * maxf(attack.reach, way.length())
	for unit: HordeUnit in index.around(
		(from + end) * 0.5, from.distance_to(end) * 0.5 + attack.line
	):
		var spot := unit.spot_towards(from)
		var closest := Geometry3D.get_closest_point_to_segment(spot, from, end)
		if spot.distance_to(closest) <= attack.line and not (
			Terrain.ground_height(spot) - Terrain.ground_height(from) > AttackAbility.CLIFF_RISE
			and Terrain.is_cliff_between(from, spot)
		):
			strike(unit, spot, damage, attack, way, count)
			_is_along = true   # one shot jumps on once
	_is_along = false
	return Vector3(end.x, Terrain.ground_height(end) + 0.5, end.z)


## A shot from a spot has hit a native at another, and goes on through those behind. Returns the spot
## of the last one it hits. See AttackAbility.goes_through.
func go_through(
		first: HordeUnit, from: Vector3, at: Vector3, damage: float, attack: AttackAbility,
		count: KillCount = null) -> Vector3:
	var start := Vector3(from.x, 0.0, from.z)
	var way := (Vector3(at.x, 0.0, at.z) - start).normalized()
	var hit_at := start.distance_to(Vector3(at.x, 0.0, at.z))
	var height := Terrain.ground_height(start)
	var further := attack.longest_reach(height) - hit_at
	if first.is_building() or further <= 0.0:
		return at
	var behind: Array = []   # [distance, native]
	for unit: HordeUnit in index.around(start + way * (hit_at + further * 0.5), further * 0.5):
		var out := unit.position - start
		out.y = 0.0
		var distance := out.dot(way)
		if unit != first and unit.state != HordeUnit.State.DEAD and distance > hit_at and (
			(out - way * distance).length() <= maxf(AttackAbility.THROUGH_WIDTH, unit.data.radius)
		) and attack.can_reach(start, height, unit.position):
			behind.append([distance, unit])
	behind.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var left := 1.0
	var end := at
	_is_along = true   # one shot jumps on once
	for one: Array in behind:
		left *= attack.goes_through
		if left < AttackAbility.LEAST_THROUGH:
			break
		var unit: HordeUnit = one[1]
		end = unit.position
		strike(unit, end, damage * left, attack, way, count, from)
		if unit.is_building():
			break
	_is_along = false
	return end


## Those that an attack from a spot can hit towards a side, within a cone of so many degrees, closest
## first. No more than so many. It looks along the way in small steps, which is quick in a dense crowd.
func in_cone(
		from: Vector3, way: Vector3, cone: float, attack: AttackAbility,
		most: int) -> Array[HordeUnit]:
	var result: Array[HordeUnit] = []
	var ahead := Vector3(way.x, 0.0, way.z).normalized()
	var height := Terrain.ground_height(from)
	var longest := attack.longest_reach(height)
	var widest := tan(deg_to_rad(cone * 0.5))
	var start := 0.0
	while start < longest and ahead != Vector3.ZERO:
		var found: Array[Array] = []
		var middle := from + ahead * (start + CONE_STEP * 0.5)
		for unit: HordeUnit in index.within(
				middle, CONE_STEP + (start + CONE_STEP) * widest):
			var out := unit.spot_towards(from) - from
			out.y = 0.0
			var far := out.dot(ahead)
			if far >= start and far < start + CONE_STEP and not unit.is_building() and (
				absf(out.cross(ahead).y) <= far * widest
				and attack.can_reach(from, height, unit.spot_towards(from))
			):
				found.append([far, unit])
		found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for one: Array in found:
			result.append(one[1])
			if result.size() >= most:
				return result
		start += CONE_STEP
	return result


## Whom each further shot of a salvo within a cone hits besides its target: those behind and beside
## it, and with too few of them the same again. from is the middle of whoever shoots.
func others_in_cone(
		from: Vector3, target: HordeUnit, attack: AttackAbility) -> Array[HordeUnit]:
	var result: Array[HordeUnit] = []
	if target.is_building():
		return result
	var hit := in_cone(from, target.spot_towards(from) - from, attack.cone, attack, attack.salvo)
	hit.erase(target)
	hit.append(target)
	for i: int in range(attack.salvo - 1):
		result.append(hit[i % hit.size()])
	return result


## Whom an attack from a muzzle that hits several at once hits besides its target.
func others_in_reach(
		muzzle: Vector3, target: HordeUnit, attack: AttackAbility) -> Array[HordeUnit]:
	var result: Array[HordeUnit] = []
	if attack.salvo <= 1:
		return result
	var from := Vector3(muzzle.x, 0.0, muzzle.z)
	var height := Terrain.ground_height(from)
	for unit: HordeUnit in index.around(from, attack.longest_reach(height)):
		if unit != target and attack.can_reach(from, height, unit.spot_towards(from)):
			result.append(unit)
	result.sort_custom(func(a: HordeUnit, b: HordeUnit) -> bool:
		return a.position.distance_squared_to(from) < b.position.distance_squared_to(from))
	return result.slice(0, attack.salvo - 1)


## A native feels what a hit or an aura from a spot does to it. dealt is the damage of that hit
## before armor.
func affect(
		unit: HordeUnit, effect: HitEffect, from: Vector3, dealt: float = 0.0,
		count: KillCount = null) -> void:
	if unit.state == HordeUnit.State.DEAD:
		return
	var was_stunned := unit.stunned_for
	unit.suffer(effect, from, dealt, count)
	if unit.is_building():
		return
	if effect.is_electric and unit.stunned_for > was_stunned:
		react(Reaction.Trigger.STUNNED, unit, count)
	if unit.afraid_for > 0.0:
		_forget_targets(unit)
	if effect.pulls > 0.0 and unit.flight == null and unit.braced <= 0.0:
		var way := from - unit.position
		way.y = 0.0
		var far := minf(effect.pulls / maxf(unit.data.weight, 1.0), way.length() - 1.0)
		if far > 0.0:
			# So fast that it has come this far when it is down again.
			_throw(unit, way.normalized() * far / (PULL_LIFT * 2.0 / Flight.GRAVITY) + (
				Vector3.UP * PULL_LIFT))


## Have everybody who fights or follows a unit do so with another one.
func distract(from: PlayerUnit, to: PlayerUnit) -> void:
	for unit: HordeUnit in units:
		if unit.unit_target == from:
			unit.unit_target = to
		if unit.goes_for == from:
			unit.goes_for = to


## A sweep of somebody at a spot lands: it throws and hurts every enemy in front of them, less the
## further away they are if the attack weakens.
func sweep(
		from: Vector3, facing: Vector3, damage: float, attack: AttackAbility,
		count: KillCount = null) -> void:
	# Before anybody is hurt, so that the dead fly too.
	if attack.push != null:
		push(from, attack.push, facing)
	for unit: HordeUnit in index.around(from, attack.reach):
		var spot := unit.spot_towards(from)
		if attack.is_in_sweep(from, facing, spot):
			if attack.impact_look() != null:
				show_blow(unit, spot, spot - from, attack)
			damage_unit(
				unit, damage * attack.share_at(from, spot, unit.data), unit.drawn_position() - from,
				attack, count)


## Hurt every enemy around a spot.
func blast(
		at: Vector3, radius: float, damage: float, types: PackedInt32Array,
		count: KillCount = null) -> void:
	for unit: HordeUnit in index.within(at, radius):
		if unit.spot_towards(at).distance_to(at) <= radius:
			damage_unit(unit, damage, unit.drawn_position() - at, null, count, 0.0, types)


## Throw everybody around a spot, on both sides, and show the explosion. It hurts nobody.
func explode(at: Vector3, force: Push, color: Color) -> void:
	push(at, force)
	unit_manager.push(at, force)
	exploded.emit(at, force, color)


## Throw the enemies around a spot, or for a sweep those in front of whoever strikes there.
## To throw those it kills as well, call this before hurting them.
func push(at: Vector3, force: Push, facing: Vector3 = Vector3.ZERO) -> void:
	for unit: HordeUnit in index.around(at, force.radius):
		if unit.braced > 0.0 or unit.is_building():
			continue
		var velocity := force.velocity_at(at, unit.drawn_position(), unit.data.weight, facing)
		if velocity == Vector3.ZERO:
			continue
		if unit.flight != null:
			unit.flight.add(velocity)
			continue
		_throw(unit, velocity)


## Throw one back from a spot by so many cells, however heavy it is.
func throw_back(unit: HordeUnit, from: Vector3, cells: float) -> void:
	if unit.braced > 0.0 or unit.flight != null or unit.is_building() or (
		unit.state == HordeUnit.State.DEAD
	):
		return
	var way := unit.drawn_position() - from
	way.y = 0.0
	if way.length_squared() < 0.0001:
		way = -unit.facing
	# So fast that it has come this far when it is down again.
	_throw(unit, way.normalized() * cells / (PULL_LIFT * 2.0 / Flight.GRAVITY) + (
		Vector3.UP * PULL_LIFT))


func _throw(unit: HordeUnit, velocity: Vector3) -> void:
	unit.flight = Flight.new(velocity, FlowField.MARGIN, true)
	# It has to find its way again from where it lands.
	_forget_targets(unit)
	unit.velocity = Vector3.ZERO
	unit.waited = 0.0
	unit.wanted_offset = Vector3.ZERO


func _forget_targets(unit: HordeUnit) -> void:
	unit.goes_for = null
	unit.unit_target = null
	_stop_attacking(unit)


## Take health from an enemy, less what its armor stops. When none is left it dies and the
## player gets its loot. Others call this instead of changing the enemy.
## way is where it was hit towards, if anywhere: that is how it falls.
## attack is what it was hit with, if that matters, and count is that of whoever did it, if that
## is one of the player's. pierced is the share of its armor that it goes through anyway. types
## are those of the damage if there is no attack, as ArmorAbility.Damage. None goes through armor.
func damage_unit(
		unit: HordeUnit, amount: float, way: Vector3 = Vector3.ZERO,
		attack: AttackAbility = null, count: KillCount = null, pierced: float = 0.0,
		types: PackedInt32Array = []) -> void:
	if unit.state == HordeUnit.State.DEAD:
		return
	if attack != null and unit.is_building():
		amount *= attack.against_buildings
		if AttackAbility.of(unit.data) != null:
			amount *= attack.against_towers
	elif attack != null and (attack.against_heavy != 1.0 or attack.against_medium != 1.0):
		amount *= attack.force_against(ArmorAbility.kind_of(unit.data))
	if not unit.is_building():
		if attack != null:
			amount *= attack.force_on(unit.data)
		amount *= _hard_ground.force_on(unit)
	if _has_shields and ShieldAbility.stops(attack) and not unit.is_building():
		var stopped := _covered(unit)
		amount *= 1.0 - stopped
		if stopped >= SHOWN_COVER and unit.is_seen:
			shots.glint(unit.drawn_position(), unit.data.height)
	var dealt := amount   # poison is marked by itself
	if unit.marked_for > 0.0:
		amount *= 1.0 + unit.marked_by
	var taken := AttackAbility.damage_to(
		unit.data, amount, types if attack == null else attack.types,
		minf(pierced + unit.corroded, 1.0))
	if recorder != null:
		recorder.dealt(count, unit.data, minf(taken, unit.hp), taken >= unit.hp, unit.position)
	if sounds != null:
		sounds.native_hit(unit.data, unit.drawn_position(), way, attack)
	var lost := 1.0 - unit.hp / unit.most_hp
	unit.hp -= taken
	if unit.hp <= 0.0:
		if unit.is_building():
			felled += unit.data.max_health
	elif attack != null:
		if attack.on_hit != null:
			affect(unit, attack.on_hit, unit.position - way)
		if not attack.elements.is_empty() and not unit.is_building():
			for element: Element in attack.elements:
				var effect := element.of_hit()
				if effect != null and effect.jumps == 0:   # the others are up to strike
					affect(unit, effect, unit.position - way, dealt * attack.imbued_every, count)
	if unit.territory != null:
		unit.territory.provoke()
	if unit.is_building():
		native_buildings.on_hurt(unit)
		if unit.hp <= 0.0:
			if count != null:
				count.wrecked += 1
			_tear_down(unit)
	elif unit.hp <= 0.0:
		_note_poison(unit)
		_count_kill(unit, count)
		var killed_by := attack.types if attack != null else types
		if killed_by.has(ArmorAbility.Damage.EXPLOSIVE):
			react(Reaction.Trigger.BLASTED, unit, count)
		_die(unit, true, _blow_of(unit, way, taken, killed_by), lost)
	else:
		deaths.hurt(unit)
		if unit.is_seen and not _is_fire and way != Vector3.ZERO:
			fluids.hurt(
				unit.data, unit.drawn_position(), unit.data.height * unit.size, way, taken / unit.most_hp)


## One of the player's has killed a native, or nobody in particular has.
func _count_kill(unit: HordeUnit, count: KillCount) -> void:
	felled += unit.data.max_health
	if count == null:
		return
	if count.is_tower and Progress.creed.is_offering():
		Economy.try_spend({Economy.MONEY: roundi(Progress.creed.offering_price)})
	count.kills += 1


## Hurt one that is on fire, or stands in it.
func burn(unit: HordeUnit, amount: float) -> void:
	_is_fire = true
	damage_unit(unit, amount)
	_is_fire = false


## The hit that killed one, for Deaths.
func _blow_of(unit: HordeUnit, way: Vector3, taken: float, types: PackedInt32Array) -> Blow:
	var cause := Blow.Cause.HIT
	if _is_fire:
		cause = Blow.Cause.FIRE
	elif types.has(ArmorAbility.Damage.EXPLOSIVE):
		cause = Blow.Cause.BLAST
	var result := Blow.new(cause, way)
	result.force = taken / unit.data.max_health
	result.cuts = types.has(ArmorAbility.Damage.SLASH)
	result.is_blunt = types.has(ArmorAbility.Damage.CRUSH)
	return result


## The share of a direct shot at a native that the shields around it stop.
func _covered(unit: HordeUnit) -> float:
	var result := 0.0
	for other: HordeUnit in index.shielders(unit.position, _widest_shield):
		if other == unit or not other.data.shields:
			continue
		var shield := ShieldAbility.of(other.data)
		if shield.covers(other.position, other.facing, unit.position):
			result += shield.share
			if result >= ShieldAbility.MOST:
				return ShieldAbility.MOST
	return result


## A native building has no health left.
func _tear_down(building: NativeBuilding) -> void:
	building.state = HordeUnit.State.DEAD
	_yield(building)
	burst.emit(building.position, building.data.radius * 2.0, building.data.color)
	native_buildings.remove(building)


## The share of a resource in its loot that a native gives. All of it if it didn't come with a wave.
func loot_share(unit: HordeUnit, type: String) -> float:
	return _spawner.plan.loot_share(type, unit.loot_strength) if unit.loot_strength > 0.0 else 1.0


## Give the player the loot of one that was killed.
func _yield(unit: HordeUnit) -> void:
	var loot := unit.data.roll_loot()
	for type: String in loot:
		loot[type] *= loot_share(unit, type)
	if not unit.is_building():
		_add_tithe(unit, loot)
	for type: String in loot.keys():
		# Many give less than one whole, so the rest waits for the next.
		var factor := Progress.factor(StatBonus.Stat.ORGANIC_LOOT) if type == Economy.ORGANIC else 1.0
		var due: float = loot[type] * factor + _loot_rest.get(type, 0.0)
		loot[type] = floori(due + 0.0001)
		_loot_rest[type] = due - loot[type]
		if loot[type] == 0:
			loot.erase(type)
	if loot.is_empty():
		return
	Economy.add(loot)
	unit_looted.emit(unit.drawn_position(), loot)


## What the faction's doctrines add to the loot of a native.
func _add_tithe(unit: HordeUnit, loot: Dictionary) -> void:
	var creed := Progress.creed
	if creed.light_organic > 0.0 and ArmorAbility.kind_of(unit.data) == ArmorAbility.Kind.LIGHT:
		loot[Economy.ORGANIC] = loot.get(Economy.ORGANIC, 0) + creed.light_organic
	if creed.tithe_every <= 0.0:
		return
	_since_tithe += 1
	if _since_tithe < creed.tithe_every:
		return
	_since_tithe = 0
	var least := Economy.MONEY
	for type: String in [Economy.STONE, Economy.TIMBER, Economy.ORGANIC]:
		if Economy.amount(type) < Economy.amount(least):
			least = type
	loot[least] = loot.get(least, 0) + roundi(creed.tithe)


## Somebody whom the light ones looked up to is dead, so they run.
func _spread_dread(from: HordeUnit) -> void:
	var creed := Progress.creed
	if creed.dread_seconds <= 0.0 or from.data.worth < creed.dread_from:
		return
	var fear := HitEffect.new()
	fear.frightens = creed.dread_seconds
	fear.frightens_to = INF
	for other: HordeUnit in index.within(from.position, creed.dread_radius):
		if other != from and not other.is_building() and (
			ArmorAbility.kind_of(other.data) == ArmorAbility.Kind.LIGHT
		):
			affect(other, fear, from.position)


## looted is false if it did that itself, which yields nothing.
func _die(unit: HordeUnit, looted: bool, blow: Blow = null, lost: float = 0.0) -> void:
	unit.state = HordeUnit.State.DEAD
	unit.unit_target = null
	unit.attack_target = null
	unit_killed.emit()
	native_fell.emit(unit)
	_spread_dread(unit)
	var at := unit.drawn_position()
	if sounds != null:
		sounds.native_died(unit.data, at)
	if looted:
		_yield(unit)
	var crew := CrewAbility.of(unit.data)
	if crew != null:
		for i: int in range(crew.count):
			if spawn(crew.enemy, unit.position, unit.territory):
				units.back().loot_strength = unit.loot_strength
	var ability := BurstAbility.of(unit.data)
	if ability != null:
		var torn := Blow.new(Blow.Cause.BLAST)
		torn.force = 1.0
		_bleed_out(unit, torn, lost)
		deaths.add_native(unit, torn, lost)
		unit.flight = null   # nothing else is left of it
		attacker = unit.data
		attacker_id = unit.get_instance_id()
		_go_off(at, ability)
	else:
		if blow == null:
			blow = Blow.new()
		_bleed_out(unit, blow, lost)
		_leave_body(unit, blow, lost)


## An enemy bursts, and hurts what the player has around it.
func _go_off(at: Vector3, ability: BurstAbility) -> void:
	for building: Node3D in BuildGrid.buildings_around(at, ability.radius):
		hit_building(building, ability.damage, ability.types)
	if ability.push != null:
		explode(at, ability.push, ability.color)
	else:
		burst.emit(at, ability.radius, ability.color)
	unit_manager.blast(at, ability.radius, ability.damage, ability.types)
	if ability.ignites:
		ignited.emit(at, ability.radius, 1.0, false)
	if ability.burns > 0.0:
		scorched.emit(at, ability.radius, ability.burns)


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

## Give everybody of the natives a number.
func number_natives(links: SaveLinks) -> void:
	for native: HordeUnit in all_natives():
		if native.state != HordeUnit.State.DEAD:
			links.add(native)


## Who lies dead is left out, and so is which way natives flow: that follows from the ground and
## what stands on it.
func save(links: SaveLinks) -> Dictionary:
	var natives: Array[Dictionary] = []
	for u: HordeUnit in units:
		if u.state == HordeUnit.State.DEAD:
			continue
		natives.append({
			"link": links.number_of(u), "type": SaveLinks.path_of(u.data),
			"territory": map.number_of_territory(u.territory), "state": u.save(links),
		})
	return {
		"natives": natives,
		"buildings": native_buildings.save(links),
		"senders_at_start": native_buildings.senders_at_start,
		"waves": _spawner.save(),
		"felled": felled, "since_tithe": _since_tithe,
		"needed": SaveLinks.paths_of(_needed.keys()),
	}


## Put everybody on the map who was there. Call restore once the player's units and buildings
## are there too.
func bring_back(saved: Dictionary, links: SaveLinks) -> void:
	native_buildings.bring_back(saved["buildings"], links)
	native_buildings.senders_at_start = saved["senders_at_start"]
	_spawner.restore(saved["waves"])
	_crowds = _spawner.crowds_of(_spawner.current_wave())
	felled = saved["felled"]
	_since_tithe = saved.get("since_tithe", 0)
	for data: EnemyData in SaveLinks.all_at(saved["needed"]):
		_needed[data] = true
	for row: Dictionary in saved["natives"]:
		var data := SaveLinks.data_at(row["type"]) as EnemyData
		_get_ready_for(data)
		var u := HordeUnit.new()
		u.data = data
		u.kind = _kinds[data]
		u.weapon = Weapon.new(AttackAbility.of(data))
		u.territory = map.territory_with(row["territory"])
		if u.territory != null:
			u.mover = Mover.new(MoveAbility.of(data))
			u.territory.natives.append(u)
		units.append(u)
		swarm.add(u)
		_note_giant(u)
		links.set_number(u, row["link"])
	_fields_outdated = true


func restore(saved: Dictionary, links: SaveLinks) -> void:
	native_buildings.restore(saved["buildings"], links)
	for i: int in range(units.size()):
		units[i].restore(saved["natives"][i]["state"], links)


## Draw everybody now, for a game that is loaded while time stands still.
func show_all() -> void:
	index.fill(native_buildings.standing)
	_draw_units(true)
