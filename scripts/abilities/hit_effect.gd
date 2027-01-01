## HitEffect — what else a hit does to a native, besides its damage. A setting of AttackAbility,
## AuraAbility and Element. HordeUnit.suffer takes it on, and HordeManager does what follows from it.
## A setting that is 0 does nothing.
class_name HitEffect
extends Resource

## Takes this share of its speed, on foot and with its arms, for so many seconds.
@export_range(0.0, 0.9) var slows: float = 0.0
@export var slow_time: float = 2.0
## The share of that which those in heavy armor feel.
@export_range(0.0, 1.0) var slows_heavy: float = 1.0

## Everything hurts it by this share more, for so many seconds.
@export var marks: float = 0.0
@export var mark_time: float = 4.0

## Takes this share of its armor for good. Several add up.
@export_range(0.0, 1.0) var corrodes: float = 0.0

## It can't do anything for so many seconds, if it weighs at least this much. Then it is safe
## from the next one for SHAKES_OFF seconds.
@export var stuns: float = 0.0
@export var stuns_from: float = 0.0
## How long that is for those in medium and in heavy armor, as a share of it.
@export_range(0.0, 1.0) var stuns_medium: float = 1.0
@export_range(0.0, 1.0) var stuns_heavy: float = 1.0
## How likely a hit does that, from 0 to 1. For the ground beside a wall it is the chance per second.
@export_range(0.0, 1.0) var stun_chance: float = 1.0
## It lasts longer for whoever is made of something that Substance.conducts.
@export var is_electric: bool = false

## Does this share of the damage of the hit once more, spread over so many seconds. Every hit adds to
## it, and no armor helps. Like the next one, only for what is made of something living.
@export var poisons: float = 0.0
@export var poison_time: float = 4.0

## Does so much damage per second, for so many seconds. This doesn't add up.
@export var stings: float = 0.0
@export var sting_time: float = 3.0

## Jumps on from whom it hit, to so many others, each at most so many cells from the last. All feel
## what stands here, and the others take this share of the damage of the hit, or this much. No armor
## helps. See HordeManager.leap.
@export var jumps: int = 0
@export var jump_reach: float = 2.5
@export var jump_share: float = 0.0
@export var jump_damage: float = 0.0

## Drags it this many cells towards whoever hit it, less if it weighs more than 1.
@export var pulls: float = 0.0

## It runs away for so many seconds, if it weighs at most this much. Then it is brave for
## SHAKES_OFF seconds.
@export var frightens: float = 0.0
@export var frightens_to: float = 1.0

const SHAKES_OFF: float = 6.0


## The same with what the faction's small modifiers add to it. See Element.
func grown(creed: Creed) -> HitEffect:
	var result: HitEffect = duplicate()
	if slows > 0.0:
		result.slows += creed.cold_slows
	if stuns > 0.0:
		result.stuns += creed.stuns_longer
	result.poisons *= 1.0 + creed.poison_damage
	result.stings *= 1.0 + creed.poison_damage
	return result
