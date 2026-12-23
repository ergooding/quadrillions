## MapRecipe — what a run starts with, and how MapGenerator shapes its map.
class_name MapRecipe
extends Resource

## Resource id -> amount.
@export var starting_amounts: Dictionary = {}

## Units that stand beside the Town Hall at the start.
@export var starting_units: Array[UnitData] = []

@export_group("Height")
## Plateaus lie at this many levels, so far apart in height.
@export var levels: int = 5
@export var level_height: float = 2.5
## Rough size of the hills, in cells.
@export var hill_size: float = 58.0
## How much of the edges between levels are ramps rather than cliffs, from 0 to 1.
@export var ramps: float = 0.5
## Around the Town Hall the ground is level up to the first distance, and as hilly as
## everywhere from the second one on.
@export var level_ground: float = 14.0
@export var full_hills: float = 32.0

@export_group("Ground")
## Ground that rises more than this within a cell is a cliff, or else a scree slope.
@export var cliff_slope: float = 1.15
@export var scree_slope: float = 0.42
## Low ground wetter than this is under water, and other wet ground is mire.
@export var lake_wetness: float = 0.42
@export var mire_wetness: float = 0.33

@export_group("Deposits")
## Higher means fewer and smaller deposits.
@export var stone_rarity: float = 0.42
@export var timber_rarity: float = 0.50
## Cells of each kind that there are at least within this distance of the Town Hall.
@export var starting_deposit: int = 16
@export var starting_distance: float = 13.0

@export_group("Checks")
## A map with more or less closed ground than this, as a share, is thrown away.
@export var least_closed: float = 0.07
@export var most_closed: float = 0.32
