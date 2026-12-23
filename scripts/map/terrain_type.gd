## TerrainType — a kind of ground and what it does to enemies that cross it.
class_name TerrainType
extends Resource

@export var id: String = ""
@export var display_name: String = ""

## How many times longer it takes to cross than plain ground. Streams bend around
## ground with a high drag if the way around is quicker.
@export var drag: float = 1.0

## How fast it pushes enemies downhill, in units/second for each unit the ground
## drops per cell. FlowField limits the push so that nobody gets stuck.
@export var slide: float = 1.0

## Nobody can cross closed ground, and nothing can be built on it.
@export var is_closed: bool = false

## Seconds of work it takes one woodcutter to clear a cell of it, or 0 if nobody can,
## and what that yields, as resource id -> amount.
@export var fell_time: float = 0.0
@export var fell_yield: Dictionary = {}

## Buildings close by don't flatten this ground.
@export var keeps_shape: bool = false

## Tint on the ground; alpha is how strong it is.
@export var color: Color = Color(1.0, 1.0, 1.0, 0.0)
