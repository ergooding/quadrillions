## TerrainType — a kind of ground and what it does to enemies that cross it.
class_name TerrainType
extends Resource

@export var id: String = ""
@export var display_name: String = ""

## How many times longer it takes to cross than plain ground. Streams bend around
## ground with a high drag if the way around is quicker.
@export var drag: float = 1.0

## How fast it pushes enemies downhill, in units/second. The direction is set by the
## patch. FlowField limits the push so that nobody gets stuck.
@export var slide: float = 0.0

## Tint on the ground; alpha is how strong it is.
@export var color: Color = Color(1.0, 1.0, 1.0, 0.0)
