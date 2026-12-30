## Substance — a material that things in the game are made of, such as wood or rock. Every
## building, unit, enemy, kind of ground and scattered thing names one. (The name Material is
## taken by Godot, for how surfaces are drawn.)
##
## It only holds properties. Rules ask for those rather than for a certain material, so
## that a new one works everywhere at once.
class_name Substance
extends Resource

@export var id: String = ""
@export var display_name: String = ""

## Water and the like: it shines, and weather picks up moisture from it.
@export var is_liquid: bool = false

## What a shot sounds like that hits it, or null for nothing. See BattleSound.
@export var hit: SoundKind = null

@export_group("Fire")
## How easily it catches fire, from 0 (never) to 1.
@export_range(0.0, 1.0) var flammability: float = 0.0
## Seconds it burns before nothing is left.
@export var burn_time: float = 0.0
## How strongly it heats what is around it while it burns, from 0 to 1.
@export_range(0.0, 1.0) var heat: float = 0.0
