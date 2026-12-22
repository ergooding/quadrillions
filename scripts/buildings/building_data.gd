## BuildingData — resource describing one building type.
## Load .tres files from res://resources/building_data/ at startup.
class_name BuildingData
extends Resource

## Unique string identifier, e.g. "town_hall", "gatherer", "wall", "tower".
@export var id: String = ""

## Human-readable name shown in the HUD.
@export var display_name: String = ""

## One or two short sentences for the HUD.
@export_multiline var description: String = ""

## Letter that starts placing it. Must not be a camera key (WASD, Q/E, R/F).
@export var hotkey: String = ""

## Footprint in grid cells (x = width, y = depth).
@export var footprint: Vector2i = Vector2i(1, 1)

## Supply cost to place. 0 = free.
@export var cost: int = 0

## Flat StandardMaterial3D color for the placeholder mesh.
@export var color: Color = Color.WHITE

## Height of the placeholder box mesh in world units.
@export var height: float = 1.0

## True if only one may exist at a time (Town Hall).
@export var unique: bool = false

## True if this building generates Supply passively.
@export var generates_supply: bool = false

## Supply generated per interval (if generates_supply is true).
@export var supply_per_tick: int = 1

## Seconds between each supply tick (if generates_supply is true).
@export var supply_tick_interval: float = 2.0

## Maximum hit-points for this building type.
## wall=60, tower=40, gatherer=30, town_hall=250.
@export var max_health: float = 60.0

## Attack range in world units. 0.0 = does not attack (non-tower buildings).
@export var attack_range: float = 0.0

## Damage dealt per attack tick. 0.0 = does not attack.
@export var attack_damage: float = 0.0

## Seconds between attack ticks. Ignored if attack_damage == 0.
@export var attack_interval: float = 1.0
