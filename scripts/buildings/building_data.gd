## BuildingData — resource describing one building type.
## Load .tres files from res://resources/building_data/ at startup.
class_name BuildingData
extends Resource

## Pages of the build menu.
enum Category { CIVIC, MILITARY, DEFENSIVE }

## Unique string identifier, e.g. "town_hall", "wall", "tower".
@export var id: String = ""

## Human-readable name shown in the HUD.
@export var display_name: String = ""

## One or two short sentences for the HUD.
@export_multiline var description: String = ""

## Page of the build menu it is on.
@export var category: Category = Category.CIVIC

## Letter that starts placing it. Must not be a camera key (WASD, Q/E, R/F).
@export var hotkey: String = ""

## Footprint in grid cells (x = width, y = depth).
@export var footprint: Vector2i = Vector2i(1, 1)

## What it costs to place, as resource id -> amount, e.g. {"money": 30}. Any mix
## of the ids in Economy works, except supplies. Empty = free.
@export var cost: Dictionary = {}

## Flat StandardMaterial3D color for the placeholder mesh.
@export var color: Color = Color.WHITE

## Height of the placeholder box mesh in world units.
@export var height: float = 1.0

## True if only one may exist at a time (Town Hall).
@export var unique: bool = false

## What it brings in every income_interval, as resource id -> amount.
@export var income: Dictionary = {}

## Seconds between deliveries of income and extracted material.
@export var income_interval: float = 5.0

## How much population it can support.
@export var supplies_provided: int = 0

## Resource it collects from deposits on the map: "stone", "timber" or "" for none.
@export var extracts: String = ""

## How many cells beyond its footprint it can collect from.
@export var extract_reach: int = 2

## Amount collected per deposit cell every income_interval.
@export var extract_per_cell: int = 1

## Units that can be trained here, in button order. Empty = none.
@export var trains: Array[UnitData] = []

## Maximum hit-points for this building type.
@export var max_health: float = 60.0

## Attack range in world units. 0.0 = does not attack (non-tower buildings).
@export var attack_range: float = 0.0

## Damage dealt per attack tick. 0.0 = does not attack.
@export var attack_damage: float = 0.0

## Seconds between attack ticks. Ignored if attack_damage == 0.
@export var attack_interval: float = 1.0
