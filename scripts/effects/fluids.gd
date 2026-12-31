## Fluids — everything wet that comes out of whoever is hurt or dies: it sprays, spurts, flies, runs
## down walls and lies on the ground, where it flows downhill, piles up and slowly dries. Made by
## main.gd as a child (NOT an autoload). HordeManager, UnitManager and Deaths say who was hit.
##
## How much one gives off is `fluids` in its data (EntityData), from 1 to 10, and what color it has is
## in its DeathLook. A part of it comes with every hit, by the health lost, and the rest at death. So a crowd
## leaves as much as it had in it, however it was killed.
##
## FluidCore (C++) moves all of it. The drops are one MultiMesh, and what lies there is a texture
## that the ground and the models show, see fluid.gdshaderinc. It is only a look.
class_name Fluids
extends Node3D

## What FluidCore goes by. Lengths are in cells, and amounts in cubic cells.
const NUMBERS: Dictionary = {
	## Drops in the air at once. With more, they land at once.
	"most_drops": 14000,
	"gravity": 13.0,
	"drag": 0.5,
	## So thick a layer stays where it is. All above that flows.
	"film": 0.010,
	## How quickly it flows: by the difference in height, and the most of it in one step.
	"pull": 0.24,
	"share": 0.21,
	## So small a difference doesn't move it, because it is sticky.
	"holds": 0.0025,
	## How much thinner it gets in a second, by which share on top, so that pools shrink from the start,
	## and by which share in water. A film is gone after 40 seconds, and a pool 0.1 deep after 3 minutes.
	"dries": 0.0002,
	"soaks": 0.012,
	"thins": 0.10,
	## The thickest that shows.
	"deepest": 0.25,
	"flow_every": 1.0 / 30.0,
	## Drops lower than this hit walls. They run down so fast, and leave this share up there.
	"wall_height": 1.5,
	"runs_down": 0.7,
	"wall_takes": 0.35,
	"wall_dries": 0.0024,
	## From how deep on it splashes when somebody walks through, and how fast.
	"stirred": 0.022,
	"kicks": 2.6,
	## The share of a pool that an explosion throws up, at its middle.
	"thrown": 0.85,
}
## Spots per cell and side.
const DETAIL: int = 4
## How much one unit of fluid is, in cubic cells.
const UNIT: float = 0.012
## The share of all it has that somebody loses with their health. The rest comes when they die.
const BY_HITS: float = 0.45
## One that burns loses most of it as steam.
const BOILED: float = 0.35
## Seconds between two pictures of the ground.
const PICTURE_EVERY: float = 1.0 / 30.0
## How many of those who walk are looked at per picture, for splashes.
const LOOKED_AT: int = 40
const MARGIN: float = 3.0

static var _current: Fluids = null
static var _followers: Array[ShaderMaterial] = []

## Set by main.gd before add_child.
var map: MapData = null
var camera_rig: CameraRig = null
var horde_manager: HordeManager = null
var unit_manager: UnitManager = null

var core := FluidCore.new()

var _colors: Dictionary = {}   # EntityData -> Color
var _drops: MultiMesh = null
var _node: MultiMeshInstance3D = null
var _ground: ImageTexture = null
var _walls: ImageTexture = null
var _water: PackedByteArray = []
var _picture_left: float = 0.0


func _init() -> void:
	name = "Fluids"
	process_mode = Node.PROCESS_MODE_PAUSABLE


func _enter_tree() -> void:
	_current = self


func _ready() -> void:
	core.setup(BuildGrid.GRID_SIZE, DETAIL, NUMBERS)
	_water = map.water_cells()
	_ground = ImageTexture.create_from_image(_image(BuildGrid.GRID_SIZE * DETAIL, core.ground_picture()))
	_walls = ImageTexture.create_from_image(_image(BuildGrid.GRID_SIZE, core.wall_picture()))
	for material: ShaderMaterial in _followers:
		show_in(material)
	_make_drops()
	Terrain.drawn.connect(_take_ground)
	BuildGrid.buildings_changed.connect(_take_cells)
	BuildGrid.buildings_lowered.connect(
		func(_buildings: Array[Node3D], _are_down: bool) -> void: _take_cells())
	_take_ground()
	_take_cells()


func _exit_tree() -> void:
	_current = null
	for material: ShaderMaterial in _followers:
		show_in(material)


func _make_drops() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	_drops = MultiMesh.new()
	_drops.transform_format = MultiMesh.TRANSFORM_3D
	_drops.use_colors = true
	_drops.mesh = quad
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/effects/fluid_drop.gdshader")
	_node = MultiMeshInstance3D.new()
	_node.multimesh = _drops
	_node.material_override = material
	_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_node.visible = false
	var side := float(BuildGrid.GRID_SIZE)
	_node.custom_aabb = AABB(Vector3(0.0, -5.0, 0.0), Vector3(side, 40.0, side))
	add_child(_node)


static func _image(side: int, bytes: PackedByteArray) -> Image:
	return Image.create_from_data(side, side, false, Image.FORMAT_RGBA8, bytes)


func _take_ground() -> void:
	core.set_ground(Terrain.shown_heights())


func _take_cells() -> void:
	var closed := PackedByteArray()
	closed.resize(_water.size())
	for cell: Vector2i in BuildGrid.closed_cells():
		closed[cell.y * BuildGrid.GRID_SIZE + cell.x] = 1
	core.set_cells(closed, _water)


## Have a material that includes fluid.gdshaderinc show what is wet in this run and in later ones.
static func follow(material: ShaderMaterial) -> void:
	if material not in _followers:
		_followers.append(material)
	show_in(material)


## The same for the material of one run only.
static func show_in(material: ShaderMaterial) -> void:
	var is_there := _current != null and _current._ground != null
	material.set_shader_parameter("fluid_map", _current._ground if is_there else null)
	material.set_shader_parameter("fluid_walls", _current._walls if is_there else null)
	# Without a size nothing is wet.
	material.set_shader_parameter("fluid_size", float(BuildGrid.GRID_SIZE) if is_there else 0.0)
	material.set_shader_parameter("fluid_deepest", NUMBERS["deepest"])


func _process(delta: float) -> void:
	_stir()
	core.step(minf(delta, 0.05))
	_picture_left -= delta
	if _picture_left <= 0.0 and core.has_changed():
		_picture_left = PICTURE_EVERY
		_ground.update(_image(BuildGrid.GRID_SIZE * DETAIL, core.ground_picture()))
		_walls.update(_image(BuildGrid.GRID_SIZE, core.wall_picture()))
	_draw_drops(camera_rig.area_in_view(MARGIN, MARGIN))


## The camera can go anywhere while time stands still, so all drops have to be there.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED and _drops != null:
		_draw_drops(Rect2(0.0, 0.0, BuildGrid.GRID_SIZE, BuildGrid.GRID_SIZE))


func _draw_drops(area: Rect2) -> void:
	var count := core.count_drops()
	_node.visible = count > 0
	if count == 0:
		return
	if count > _drops.instance_count:
		# Some extra, because changing the size takes longer.
		_drops.instance_count = count * 2 + 64
	_drops.buffer = core.drops_in(area, _drops.instance_count)
	_drops.visible_instance_count = core.count_shown()


## Some of those who walk, others every time. FluidCore knows who walks through something.
func _stir() -> void:
	var at := PackedVector3Array()
	var ways := PackedVector3Array()
	var natives := horde_manager.units
	for i: int in range(mini(LOOKED_AT, natives.size())):
		var u: HordeUnit = natives[randi() % natives.size()]
		if u.is_seen and u.flight == null and u.velocity.length_squared() > 1.0:
			at.append(u.drawn_position())
			ways.append(u.velocity)
	if not unit_manager.units.is_empty():
		for i: int in range(6):
			var unit: PlayerUnit = unit_manager.units.pick_random()
			if unit.mover.is_walking():
				var bodies := unit.bodies()
				at.append(bodies[randi() % bodies.size()])
				ways.append(unit.mover.facing * 2.0)
	if not at.is_empty():
		core.stir(at, ways)


# ---------------------------------------------------------------------------
# Who is hurt
# ---------------------------------------------------------------------------

func color_of(data: EntityData) -> Color:
	if not _colors.has(data):
		_colors[data] = DeathLook.of(data).fluid_of(data)
	return _colors[data]


## Somebody lost a share of their health to a hit towards way, at a spot on flat ground, and is so tall.
func hurt(data: EntityData, at: Vector3, tall: float, way: Vector3, share: float) -> void:
	var units := data.fluids * BY_HITS * minf(share, 1.0)
	if units <= 0.0:
		return
	var out := Vector3(way.x, 0.0, way.z).normalized() * 0.8 + Vector3.UP * 0.45
	core.spray(
		Terrain.lift(at) + Vector3.UP * tall * randf_range(0.4, 0.8), out, 3.4 + sqrt(tall), 0.45,
		units * UNIT, clampi(2 + int(units * 9.0), 3, 26), _drop_size(tall), color_of(data))


## Somebody died, of a blow. lost is the share of their health that was gone before.
func kill(data: EntityData, at: Vector3, tall: float, blow: Blow, lost: float) -> void:
	var units := data.fluids * (1.0 - BY_HITS * clampf(lost, 0.0, 1.0))
	if units <= 0.0:
		return
	var color := color_of(data)
	var size := _drop_size(tall)
	var middle := Terrain.lift(at) + Vector3.UP * tall * 0.5
	if blow.cause == Blow.Cause.FIRE:
		core.spurt(
			middle, Vector3.UP, 2.2, units * UNIT * BOILED, 0.6 + units * 0.1, size * 0.8, tall * 0.3, color)
		return
	if blow.cause == Blow.Cause.BLAST:
		# All of it at once, and everywhere.
		core.spray(
			middle, Vector3.UP * 0.55 + blow.way * 0.35, 6.0 + units * 0.35, 0.85, units * UNIT * 0.8,
			14 + int(units * 10.0), size * 1.15, color)
		core.spill(at, units * UNIT * 0.2, 0.25 + tall * 0.25, color)
		return
	core.spray(
		middle, blow.way * 0.8 + Vector3.UP * 0.5, 4.2 + units * 0.25, 0.4, units * UNIT * 0.35,
		8 + int(units * 5.0), size, color)
	core.spill(at, units * UNIT * 0.15, 0.2 + tall * 0.2, color)
	# And then it keeps coming, out of one hole or more.
	var holes := 1 + int(units / 3.0)
	for i: int in range(holes):
		var out := (blow.way if i == 0 else Vector3.ZERO) + Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * 0.6
		if blow.cuts:
			out *= 0.5
		core.spurt(
			middle + Vector3.UP * tall * randf_range(-0.1, 0.35),
			out.normalized() * randf_range(0.35, 0.7) + Vector3.UP * randf_range(0.7, 1.0),
			(3.6 + units * 0.3) * (1.25 if blow.cuts else 1.0), units * UNIT * 0.5 / holes,
			0.55 + units * 0.14, size * 0.85, tall * 0.45, color)


## The same for one whom nobody sees: it only lies there.
func leave(data: EntityData, at: Vector3, tall: float) -> void:
	if data.fluids > 0:
		core.spill(at, data.fluids * UNIT, 0.3 + tall * 0.3, color_of(data))


static func _drop_size(tall: float) -> float:
	return 0.045 + 0.022 * sqrt(tall)


## Something blew up or came down hard, and throws up what lies around.
func burst(at: Vector3, radius: float) -> void:
	core.burst(at, radius, 3.0 + radius * 1.1)


# ---------------------------------------------------------------------------
# Trimmings, which hardly add to what is there
# ---------------------------------------------------------------------------

## Something wet hits the ground there, so wide.
func mark(at: Vector3, way: Vector3, width: float, color: Color) -> void:
	core.spill(at + way * width * 0.3, minf(width * width, 4.0) * NUMBERS["film"] * 0.7, width * 0.6, color)


## A bit more out of somebody who is in their throes. from has the height included, and force is how
## fast it comes.
func gush(from: Vector3, way: Vector3, drops: int, force: float, height: float, color: Color) -> void:
	var out := (way + Vector3(randf_range(-1.0, 1.0), 0.9, randf_range(-1.0, 1.0))).normalized()
	core.spray(from, out, 4.0 * force, 0.3, drops * UNIT * 0.012, drops, _drop_size(height) * 0.9, color)


## One drop, from something that flies.
func drip(from: Vector3, velocity: Vector3, size: float, color: Color) -> void:
	core.spray(from, velocity, 1.0, 0.3, UNIT * 0.015, 1, size, color)
