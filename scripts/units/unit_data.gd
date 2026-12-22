## UnitData — resource describing one type of unit the player can train.
## Add a type by creating a .tres in res://resources/unit_data/ and listing it in
## the `trains` of a building's data file. No code changes needed.
class_name UnitData
extends Resource

## Unique string identifier, e.g. "mauler".
@export var id: String = ""

## Human-readable name.
@export var display_name: String = ""

## One or two short sentences for the HUD.
@export_multiline var description: String = ""

## Letter that trains it while its building is selected. Must not be a camera key
## (WASD, Q/E, R/F).
@export var hotkey: String = ""

## What training one costs, as resource id -> amount.
@export var cost: Dictionary = {}

## Seconds it takes to train.
@export var train_time: float = 10.0

@export var max_health: float = 40.0

## World units per second.
@export var speed: float = 3.5

@export var attack_damage: float = 5.0

## Seconds between attacks.
@export var attack_interval: float = 1.0

## How close an enemy must be to be hit. Below about 1.5 it can't reach over a
## wall; from SHOT_RANGE up, attacks are drawn as shots.
@export var attack_range: float = 1.1

## It goes after enemies that come this close to its post.
@export var guard_range: float = 8.0

## Placeholder capsule look.
@export var color: Color = Color.WHITE
@export var radius: float = 0.35
@export var height: float = 1.2

const SHOT_RANGE: float = 2.0
