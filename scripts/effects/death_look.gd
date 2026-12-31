## DeathLook — how a unit of the player or a local dies, from the blow to what is left of it. A
## setting of EntityData; the files are in resources/death_looks/. Deaths plays it.
## It decides nothing: whoever has no health is gone from the game at once.
class_name DeathLook
extends Resource

const BLOOD := Color(0.66, 0.03, 0.06)
const BLOODY: float = 0.68

## What runs in it. Without any alpha it has the color of the type.
@export var fluid: Color = Color(0.78, 0.07, 0.34)
## An engine: it leaks steam and smoke and throws sparks, instead of bleeding.
@export var is_machine: bool = false
@export var steam: Color = Color(0.62, 0.62, 0.60)
## How wide the puddle is that it leaves, compared to its height.
@export var pool: float = 0.7

@export_group("Torn apart")
## Into how many pieces it breaks. They are cut out of its model, whatever that is.
@export var pieces: int = 7
## A last blow that takes at least this share of its full health tears it apart at once.
@export var torn_from: float = 0.5
## How fast the pieces fly, in world units per second.
@export var burst_speed: float = 4.5
## An explosion tears this share of them apart. The others fly as they are.
@export_range(0.0, 1.0) var torn_by_blast: float = 0.6
## And how much faster the pieces fly then.
@export var blast_force: float = 1.0

@export_group("Before it falls")
## How likely it is to lose its pressure: it swells and spurts for a while, and bursts. The
## others fall over.
@export_range(0.0, 1.0) var bursts: float = 0.45
## How likely it is to lose its head to a hit, if its model has one that comes off, and to go on
## for a while without. And how likely the hit is to spin it around. A cut goes through the middle,
## and a heavy blow sends it into the air, this often.
@export_range(0.0, 1.0) var headless: float = 0.0
@export_range(0.0, 1.0) var spins: float = 0.0
@export_range(0.0, 1.0) var halved: float = 0.0
@export_range(0.0, 1.0) var launched: float = 0.0
## How long that takes, or for a giant how long it staggers, in seconds.
@export var throes: float = 0.8
## How long one that burns flails about, in seconds.
@export var flails: float = 1.2
## A giant: it always staggers while parts of it give way, and then comes down so hard that
## the ground shakes.
@export var is_giant: bool = false
## What explodes in the end, instead of falling over, or null. It hurts and throws nobody.
@export var cooks_off: Push = null

@export_group("After it fell")
## Seconds that the body lies there before it sinks into the ground.
@export var lies: float = 5.0


## How a type dies. Keep the answer: load is slow even for a file that is there already.
static func of(data: EntityData) -> DeathLook:
	if data.death != null:
		return data.death
	var usual := "common"
	if data is EnemyData:
		usual = "local_light" if data.splats else "local"
	elif data is UnitData and data.is_large():
		usual = "giant"
	# Not preload: these files need this script first.
	return load("res://resources/death_looks/%s.tres" % usual)


## What runs in one of a type. Without a color of its own it is blood with a tint of the type, or a
## pool of it would pass for sand.
func fluid_of(data: EntityData) -> Color:
	return fluid if fluid.a > 0.0 else data.color.lerp(BLOOD, BLOODY)
