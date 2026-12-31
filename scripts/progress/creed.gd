## Creed — what doctrines and small modifiers change about the world itself, and not about one type
## of building or unit: that is a TypeChange. Progress.creed adds up those of everything that the
## faction has. A setting that is 0 does nothing.
##
## Each says who does the work.
class_name Creed
extends Resource

@export_group("Fire")
## A local that dies while it burns sets fire to so many others, this close to it. BurningBodies.
@export var burning_spreads: float = 0.0
@export var burning_reach: float = 0.0
## Locals burn for so many seconds longer. BurningBodies.
@export var burns_longer: float = 0.0

@export_group("Elements")
## Cold takes this share of their speed more, stuns last so many seconds longer, and poison does this
## share more damage. HitEffect.grown.
@export var cold_slows: float = 0.0
@export var stuns_longer: float = 0.0
@export var poison_damage: float = 0.0
## A bolt that jumps on to a local who is slowed doesn't use up one of its jumps, so many times.
## HordeManager.leap.
@export var slowed_jumps: float = 0.0
## What happens when two elements meet. HordeManager.react.
@export var reactions: Array[Reaction] = []

@export_group("Ground")
## For every cell that a local has walked where the player can build, it takes this share more
## damage, up to a most. HardGround.
@export var trodden_damage: float = 0.0
@export var trodden_most: float = 0.0
## So much more damage to locals in a gap that is one cell wide. HardGround.
@export var narrow_damage: float = 0.0

@export_group("Dread")
## When a local worth this many Gun Towers or more dies, those in light armor around it run away for
## so many seconds. HordeManager.
@export var dread_seconds: float = 0.0
@export var dread_radius: float = 0.0
@export var dread_from: float = 0.0

@export_group("Kills")
## Every so many locals killed drop so much of the resource that the player has least of.
## HordeManager.
@export var tithe_every: float = 0.0
@export var tithe: float = 0.0
## Light troops drop so much more organic material. Fractions are saved up. HordeManager.
@export var light_organic: float = 0.0

@export_group("Money")
## Every so many seconds the money in store pays this share of itself, up to a most. Economy.
@export var interest: float = 0.0
@export var interest_time: float = 0.0
@export var interest_most: float = 0.0
## While there is more money than this, towers do so much more damage, and each local that they kill
## costs so much money. Weapon and HordeManager.
@export var offering_from: float = 0.0
@export var offering_damage: float = 0.0
@export var offering_price: float = 0.0

@export_group("Walls")
## So much more health for a tower that touches a wall, and for a wall that touches a tower.
## Masonry.
@export var walled_tower_health: float = 0.0
@export var towered_wall_health: float = 0.0


## Add another one to this, so many times over.
func add(other: Creed, count: int = 1) -> void:
	for property: Dictionary in get_script().get_script_property_list():
		if property.type == TYPE_FLOAT:
			set(property.name, get(property.name) + other.get(property.name) * count)
	reactions.append_array(other.reactions)


## True while the money in store makes towers stronger.
func is_offering() -> bool:
	return offering_damage > 0.0 and Economy.amount(Economy.MONEY) > offering_from
