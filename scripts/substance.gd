## Substance — a material that things in the game are made of, such as wood or rock. Every
## building, unit and enemy has one, which follows from its model: see MadeOf. Kinds of ground and
## scattered things name theirs. (The name Material is taken by Godot, for how surfaces are drawn.)
##
## Everything that follows from a material is in its file. Rules ask for those rather than for a certain material, so
## that a new one works everywhere at once.
class_name Substance
extends Resource

@export var id: String = ""
@export var display_name: String = ""

## The tiles of made.png that show it, by their names in art/kit.py. art/made_of.py goes by them.
@export var tiles := PackedStringArray()
## Above 0 for what bodies are made of: whoever can be alive counts as it from this share of the
## surface on. See MadeOf.
@export_range(0.0, 1.0) var living_from: float = 0.0

## Water and the like: it shines, and weather picks up moisture from it.
@export var is_liquid: bool = false

## What a shot sounds like that hits it, and a blow by hand, or null for nothing. See BattleSound.
@export var hit: SoundKind = null
@export var blow: SoundKind = null

@export_group("Elements")
## Poison works on it.
@export var is_poisonable: bool = false
## How many times as long lightning stuns it.
@export var conducts: float = 1.0

## What flies off where a heavy blow lands, and whether it throws sparks. See Shots.strike.
@export var chips: Color = Color(0.3, 0.28, 0.26)
@export var sparks: bool = false

@export_group("Fire")
## How easily it catches fire, from 0 (never) to 1.
@export_range(0.0, 1.0) var flammability: float = 0.0
## Seconds it burns before nothing is left.
@export var burn_time: float = 0.0
## How strongly it heats what is around it while it burns, from 0 to 1.
@export_range(0.0, 1.0) var heat: float = 0.0
