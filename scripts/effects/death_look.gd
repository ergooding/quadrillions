## DeathLook — how a unit of the player dies, from the blow to what is left of it. A setting
## of UnitData; the files are in resources/death_looks/. UnitDeaths plays it.
## It decides nothing: the unit is gone from the game as soon as it has no health.
class_name DeathLook
extends Resource

## What runs in it.
@export var fluid: Color = Color(0.78, 0.07, 0.34)
## How wide the puddle is that it leaves, compared to its height.
@export var pool: float = 0.7

@export_group("Torn apart")
## Into how many pieces it breaks. They are cut out of its model, whatever that is.
@export var pieces: int = 7
## A last blow that takes at least this share of its full health tears it apart at once.
@export var torn_from: float = 0.5
## How fast the pieces fly, in world units per second.
@export var burst_speed: float = 4.5

@export_group("Before it falls")
## How likely it is to lose its pressure: it swells and spurts for a while, and bursts. The
## others fall over.
@export_range(0.0, 1.0) var bursts: float = 0.45
## How long that takes, or for a giant how long it staggers, in seconds.
@export var throes: float = 0.8
## How long one that burns flails about, in seconds.
@export var flails: float = 1.2
## A giant: it always staggers while parts of it give way, and then comes down so hard that
## the ground shakes.
@export var is_giant: bool = false

@export_group("After it fell")
## Seconds that the body lies there before it sinks into the ground.
@export var lies: float = 5.0


## How a type of unit dies.
static func of(data: UnitData) -> DeathLook:
	if data.death != null:
		return data.death
	# Not preload: these files need this script first.
	return load("res://resources/death_looks/%s.tres" % ("giant" if data.is_large() else "common"))
