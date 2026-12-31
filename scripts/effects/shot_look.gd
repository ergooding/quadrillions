## ShotLook — what the shots of a weapon look like, from the flash at its muzzle to where they
## hit. A setting of AttackAbility; the files are in resources/shot_looks/. Shots draws them.
## It decides nothing: when a hit counts is up to AttackAbility.
class_name ShotLook
extends Resource

@export_group("Shot")
## How many fly at once, and how far apart they hit, in world units.
@export var count: int = 1
@export var scatter: float = 0.0
## They fly behind one another, so far apart, in world units, instead of all side by side. It makes a
## stream of what fires very fast. Only the first of them shows a hit.
@export var apart: float = 0.0
## World units per second. Only a look: what doesn't fly in a high arc hits at once.
@export var speed: float = 70.0
## How long and thick each is.
@export var length: float = 1.4
@export var width: float = 0.07
## A soft, dull thing such as a stone, instead of something that glows.
@export var is_dull: bool = false
## A ray that stays until the next hit, instead of something that flies.
@export var is_beam: bool = false
## What every third piece of a blast is, next to the shot_color of the attack. See Shots.fan.
@export var second_color: Color = Color(0.9, 0.85, 0.7)
## How high the arc is, as a share of the distance.
@export var arc: float = 0.0

@export_group("Muzzle")
## How large the flash is, in world units, and how strongly it lights up what is around it.
@export var flash: float = 0.5
@export var light: float = 1.0
## How many clouds of smoke come out.
@export var smoke: int = 2
## How many barrels the weapon has. They take turns, unless several shots fly at once.
@export var barrels: int = 1
## With several parts called barrel, they go off one after the other, so far apart, as a share of the
## time between two shots. Each has its own flash and its part of what flies. 0 is all at once.
@export var in_turn: float = 0.0
## How far they kick back, in world units, and how far the turret rocks, in degrees. With a kick of 0,
## the model moves its barrels in "fire".
@export var kick: float = 0.14
@export var rock: float = 3.0

@export_group("Hit")
## How large the flash is where it hits, in world units, and how much flies off.
@export var impact: float = 0.4
@export var sparks: int = 5

@export_group("Sound")
## What each shot sounds like, or null for a plain one. See BattleSound.
@export var sound: SoundKind = null
## It is only heard once for so many shots, because the sound is that of as many.
@export var heard_every: int = 1
## What is heard when it has fired all of its rounds and loads, or null. See AttackAbility.rounds.
@export var reload: SoundKind = null
## What is heard before it, from when a blast with a wind_up begins, or null.
@export var build_up: SoundKind = null


## The same shots, but thicker, and with more of a flash and a hit, by this factor.
func enlarged(by: float) -> ShotLook:
	var result: ShotLook = duplicate()
	result.width *= by
	result.flash *= by
	result.impact *= by
	result.kick *= minf(by, 1.3)
	return result
