## TerrainType — a kind of ground and what it does to enemies that cross it.
class_name TerrainType
extends Resource

@export var id: String = ""
@export var display_name: String = ""

## What the ground is made of.
@export var material: Substance = null

## How many times longer it takes to cross than plain ground. Streams bend around
## ground with a high drag if the way around is quicker.
@export var drag: float = 1.0

## How fast it pushes enemies downhill, in units/second for each unit the ground
## drops per cell. FlowField limits the push so that nobody gets stuck.
@export var slide: float = 1.0

## Nobody can cross closed ground, and nothing can be built on it. Things that stand on
## open ground can close it too, see BlockAbility.
@export var is_closed: bool = false

## Buildings close by don't flatten this ground.
@export var keeps_shape: bool = false

## Shots from below don't get past it to what lies higher; see AttackAbility.
@export var stops_shots: bool = false

## Tint on the ground; alpha is how strong it is.
@export var color: Color = Color(1.0, 1.0, 1.0, 0.0)
