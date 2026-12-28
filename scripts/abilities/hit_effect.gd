## HitEffect — what else a hit does to a native, besides its damage. A setting of AttackAbility
## and AuraAbility. HordeUnit.suffer takes it on, and HordeManager does what follows from it.
## A setting that is 0 does nothing.
class_name HitEffect
extends Resource

## Takes this share of its speed, on foot and with its arms, for so many seconds.
@export_range(0.0, 0.9) var slows: float = 0.0
@export var slow_time: float = 2.0

## Everything hurts it by this share more, for so many seconds.
@export var marks: float = 0.0
@export var mark_time: float = 4.0

## Takes this share of its armor for good. Several add up.
@export_range(0.0, 1.0) var corrodes: float = 0.0

## It can't do anything for so many seconds, if it weighs at least this much. Then it is safe
## from the next one for SHAKES_OFF seconds.
@export var stuns: float = 0.0
@export var stuns_from: float = 0.0

## Drags it this many cells towards whoever hit it, less if it weighs more than 1.
@export var pulls: float = 0.0

## It runs away for so many seconds, if it weighs at most this much. Then it is brave for
## SHAKES_OFF seconds.
@export var frightens: float = 0.0
@export var frightens_to: float = 1.0

const SHAKES_OFF: float = 6.0
