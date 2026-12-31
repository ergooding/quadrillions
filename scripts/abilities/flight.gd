## Flight — the movement of one native, unit or member of a squad that was thrown, from the
## push until it is back on its feet. Whoever owns it keeps the position and moves it with
## move every physics frame, and leaves it alone otherwise.
##
## It falls, bounces, slides, lies for a moment and gets up. It never gets into or over
## anything that closes the way, neither buildings nor cliffs: it bounces off. So nobody
## leaves the part of a maze they were in. It only looks at the cells beside it, so that
## hundreds can fly at once. The movement itself is in C++, see native/src/flight.cpp.
class_name Flight
extends FlightCore

## What a saved game has of it, which is everything.
const SAVED: Array[StringName] = [
	&"velocity", &"height", &"way", &"tilt", &"_margin", &"_is_native", &"_keeps_line",
	&"_spin", &"_rest", &"_is_down", &"_time", &"_lies", &"dead_lies", &"_tips_from",
]

const GRAVITY: float = 20.0
## No faster than this, so that nothing gets past a cell without looking at it.
const TOP_SPEED: float = 14.0
## What is left of the speed after hitting the ground, upwards and along it, and a wall.
const BOUNCE: float = 0.32
const SKID: float = 0.6
const OFF_WALL: float = 0.35
## A slower fall than this doesn't bounce.
const LEAST_BOUNCE: float = 3.5
## How fast sliding ends, in units/second per second.
const FRICTION: float = 14.0
## Only who is thrown up faster than this tumbles. Others slide on their feet.
const TUMBLES_FROM: float = 3.0
## Seconds that it lies there, and that getting up takes.
const LIES: float = 0.35
const GETS_UP: float = 0.3
## Seconds after getting up in which it can't be thrown again. Otherwise a few Mortars could
## keep a swarm off its feet forever.
const BRACED: float = 2.0
## The dead lie a little longer and then sink into the ground.
const DEAD_LIES: float = 1.6
const DEAD_SINKS: float = 1.2
const SINK_SPEED: float = 0.5
## How fast one who is shot dead starts to tip over, in radians per second, at a weight of 1,
## and how fast it is knocked back.
const KNOCK_OVER: float = 4.0
const KNOCK_BACK: float = 1.8
## What is left of the turn when the body hits the ground and bounces up a little.
const BODY_BOUNCE: float = 0.22

const NUMBERS: Dictionary = {
	"gravity": GRAVITY, "bounce": BOUNCE, "skid": SKID, "off_wall": OFF_WALL,
	"least_bounce": LEAST_BOUNCE, "friction": FRICTION, "lies": LIES, "gets_up": GETS_UP,
	"dead_sinks": DEAD_SINKS, "sink_speed": SINK_SPEED, "body_bounce": BODY_BOUNCE,
}

# What FlightCore keeps:
#
# velocity     along the ground, and upwards
# height       how high above the ground it is
# way, tilt    which way it was thrown, and how far it has turned over that way, in radians
# dead_lies    seconds that a body lies there
# _margin      the room it keeps to whatever closes the way
# _is_native   true for natives, whom standing units stop as well
# _keeps_line  after hitting something it goes back the way it came, so that nothing lies between
#              where it was and where it ends. For members of a squad, who walk straight back.
# _rest        the turn it comes to rest at
# _tips_from   for one who tips over with its feet on the ground: how high its middle is, or 0


static func _static_init() -> void:
	FlightCore.set_up(NUMBERS, _is_open)


func _init(push: Vector3, margin: float, is_native: bool, keeps_line: bool = false) -> void:
	_margin = margin
	_is_native = is_native
	_keeps_line = keeps_line
	dead_lies = DEAD_LIES
	add(push)


## The fall of one who was killed on its feet: it tips over towards a side, tall ones slower.
static func fall(
		towards: Vector3, tall: float, weight: float, margin: float, is_native: bool = true) -> Flight:
	var result := Flight.new(Vector3.ZERO, margin, is_native)
	var force := 1.0 / sqrt(maxf(weight, 0.3))
	result.way = towards
	result.velocity = towards * KNOCK_BACK * force
	result._spin = KNOCK_OVER * force
	result._rest = PI * 0.5
	result._tips_from = tall * 0.5
	return result


## Another push while it flies.
func add(push: Vector3) -> void:
	# Several at once don't send it into the clouds.
	var up := maxf(velocity.y, push.y)
	velocity += push
	velocity.y = up
	velocity = velocity.limit_length(TOP_SPEED)
	_tips_from = 0.0
	var along := Vector3(push.x, 0.0, push.z)
	if along.length_squared() > 0.0001:
		way = along.normalized()
	if push.y >= TUMBLES_FROM:
		_spin = randf_range(5.0, 11.0)
	_is_down = false


# From FlightCore:
#
# is_flying      false once it is on the ground
# is_moving      false once it lies still, at least for now
# is_going_on    false once it stands again
# is_body_there  false once one who died has disappeared
# move           go on from a position for a moment. Returns the new position
# move_dead      the same for one who died: it stays down, and sinks


## Whether somebody who flies can get to a cell.
static func _is_open(x: int, y: int, is_native: bool) -> bool:
	var cell := Vector2i(x, y)
	if is_native:
		return BuildGrid.is_free(cell) and BuildGrid.stand_at(cell) == null
	return BuildGrid.is_free(cell) or NavManager.is_shallow(cell)   # units wade out again


## For a saved game. There is none for somebody who isn't thrown.
static func save(flight: Flight) -> Dictionary:
	return SaveLinks.pick(flight, SAVED) if flight != null else {}


static func restore(saved: Dictionary) -> Flight:
	if saved.is_empty():
		return null
	var result := Flight.new(Vector3.ZERO, 0.25, false)
	SaveLinks.put(result, SAVED, saved)
	return result
