## ImpactLook — what one sees where a blow by hand lands, so that it is clear what was hit.
## Heavy ones have theirs as a setting of AttackAbility, and all others share one per type of damage,
## see AttackAbility.impact_look. The files are in resources/impact_looks/. Shots draws them, and what
## flies off depends on the Substance that was hit. It decides nothing.
class_name ImpactLook
extends Resource

## How large the flash is, in world units, and how many rays shoot out around it.
@export var flash: float = 1.2
@export var rays: int = 8
## How long the mark of a blade is that cuts across what was hit, and of a point that goes into it.
@export var cut: float = 0.0
@export var stab: float = 0.0
## Sparks from metal, or pieces of anything else, and how fast they fly.
@export var pieces: int = 12
@export var speed: float = 6.0
## How widely they fly: 0 back at whoever struck, 1 to all sides.
@export_range(0.0, 1.0) var spread: float = 0.7
## Seconds over which they come, for what keeps grinding.
@export var lasts: float = 0.0
## Clouds of dust along what was hit.
@export var dust: int = 4
## How far a building is pushed, in world units, and how large an explosion the camera feels.
@export var jolt: float = 0.08
@export var shake: float = 0.0
## It does all else that an explosion of that size does as well: it upsets the reception and throws
## up pools.
@export var is_like_blast: bool = false
## Many strike like this at once, so a few are left out where they come too densely. See Shots.strike.
@export var is_common: bool = false
