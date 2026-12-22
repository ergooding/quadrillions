## EnemyData — resource describing one enemy type.
## Add a type by creating a .tres in res://resources/enemy_data/ and using it in
## a wave schedule. No code changes needed.
class_name EnemyData
extends Resource

## Unique string identifier, e.g. "zombie".
@export var id: String = ""

## Human-readable name.
@export var display_name: String = ""

## Hit-points at spawn.
@export var max_health: float = 10.0

## Each unit gets a random speed in this range (world units per second).
@export var min_speed: float = 2.5
@export var max_speed: float = 3.5

## Damage dealt to a building per hit, and seconds between hits.
@export var attack_damage: float = 5.0
@export var attack_interval: float = 1.0

## Distance from the Town Hall's center at which the unit stops and attacks it.
@export var attack_range: float = 1.2

## Placeholder capsule look.
@export var color: Color = Color(0.55, 0.05, 0.05, 1.0)
@export var radius: float = 0.3
@export var height: float = 1.2
