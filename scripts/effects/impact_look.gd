## ImpactLook — what one sees where a heavy blow by hand lands, so that it is clear what was hit.
## A setting of AttackAbility; the files are in resources/impact_looks/. Shots draws them, and what
## flies off depends on the Substance that was hit. It decides nothing.
class_name ImpactLook
extends Resource

## How large the flash is, in world units, and how many rays shoot out around it.
@export var flash: float = 1.2
@export var rays: int = 8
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
