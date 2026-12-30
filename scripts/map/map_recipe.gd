## MapRecipe — what a run starts with, and how MapGenerator shapes its map.
class_name MapRecipe
extends Resource

## Resource id -> amount.
@export var starting_amounts: Dictionary = {}

## Units that stand beside the Town Hall at the start.
@export var starting_units: Array[UnitData] = []

## What it does to the settlement if there are supplies for only half of the population or
## less. If only a few go short, it is less in proportion. Nobody dies of it.
@export var shortage: Array[StatBonus] = []

@export_group("Height")
## Plateaus lie at this many levels, so far apart in height.
@export var levels: int = 5
@export var level_height: float = 2.5
## Rough size of a plateau, in cells. Neighbors at the same level are one larger plateau.
@export var plateau_size: float = 26.0
## Rough size of the hills that plateaus form together, in cells. Higher means that more
## neighbors are at the same level.
@export var hill_size: float = 62.0
## The plateau in the middle of the map, where the Town Hall can always land, reaches at least
## this far.
@export var level_ground: float = 17.0

@export_group("Ramps")
## Between plateaus there are cliffs, except where a ramp leads up one level. This many of
## the borders where there could be one have one, from 0 to 1. Every plateau gets at least
## the one that connects it to the Town Hall.
@export var ramps: float = 0.45
## Cells across a ramp, and along it for one level.
@export var ramp_width: int = 7
@export var ramp_length: int = 8
## Nothing grows and there is no water this many cells before and after a ramp.
@export var ramp_clearance: int = 3

@export_group("Ground")
## Ground that rises more than this within a cell is a cliff, which nobody can cross.
## A ramp rises by up to one and a half times level_height / ramp_length.
@export var cliff_slope: float = 0.6
## Low ground wetter than this is under water, and other wet ground is mire.
@export var lake_wetness: float = 0.42
@export var mire_wetness: float = 0.33

@export_group("Deposits")
## Higher means fewer and smaller deposits.
@export var stone_rarity: float = 0.45
@export var timber_rarity: float = 0.3
## Rough size of the outcrops and the forests, in cells.
@export var outcrop_size: float = 14.0
@export var forest_size: float = 16.0
## How much more rock there is beside cliffs than in the open. Higher means more.
@export var cliff_stone: float = 0.12
## How wide the edge of loose rocks or trees is, around the inside that nobody gets
## through. Higher means wider.
@export var outcrop_edge: float = 0.05
@export var forest_edge: float = 0.05
## Within this distance of the middle of the map only the starting deposits are in the way, to
## leave room for a base.
@export var dense_distance: float = 14.0
## Cells of each kind that there are at least within this distance of the middle.
@export var starting_deposit: int = 24
@export var starting_distance: float = 13.0

@export_group("Settlements")
## Cells along each side of a settlement.
@export var settlement_size: int = 9
## The best ones reach this many cells further to every side, where there is room.
@export var settlement_growth: int = 2
## How many buildings the poorest and the best one have.
@export var fewest_buildings: int = 5
@export var most_buildings: int = 13
## How far around a settlement the natives look for things to collect and water.
@export var settlement_reach: int = 7
## This many deposit cells in reach are as good as it gets.
@export var rich_deposits: int = 180
## A lake counts from this many cells in reach. Then a spot is better the more of the
## land in reach is flat, and flat_shore, as a share, is as good as it gets. Flat is
## firm ground that rises less than flat_slope within a cell.
@export var least_water: int = 20
@export var flat_shore: float = 0.7
@export var flat_slope: float = 0.2
## Natives only settle on spots at least this good, from 0 to 1.
@export var least_worth: float = 0.4
@export var most_settlements: int = 5
## Least distances in cells to the middle of the landing circle and to each other. The first must be larger
## than landing_radius by as much as the Town Hall sees, or a run could start beside natives.
@export var settlement_distance: float = 75.0
@export var settlement_spacing: float = 42.0

@export_group("Territories")
## The groups of natives that hold a post out in the world, each in a territory of its own.
@export var native_groups: Array[NativeGroup] = []
## About how many territories there are, besides those beside settlements.
@export var most_territories: int = 8
## The share of the settlements that have one beside them.
@export var guarded_settlements: float = 0.5
## Cells between the middles of two territories, and between the Town Hall and the edge of one.
@export var territory_spacing: float = 24.0
@export var territory_distance: float = 20.0
## Closer to the middle of the map than this is near, and beyond it far.
@export var far_distance: float = 58.0

@export_group("Finds")
## What lies around for the player's units to take, and how many of these there are. Each needs
## a FindAbility.
@export var loose_finds: Array[SceneryData] = []
@export var most_loose_finds: int = 9
## What lies in the territories of natives, one in each.
@export var guarded_finds: Array[SceneryData] = []
## Cells between two of them, and between the area where the Town Hall can land and any of them.
@export var find_spacing: float = 20.0
@export var find_distance: float = 5.0

@export_group("Landing")
## The radius of the circle that the player brings down on the map, and that the Town Hall lands
## in.
@export var landing_radius: float = 30.0
## There must be this many open cells on every side of it.
@export var landing_room: int = 1
## The circle can't go down where the Town Hall has fewer spots to land than this.
@export var landing_spots: int = 100

@export_group("Checks")
## A map with fewer settlements than this is thrown away.
@export var least_settlements: int = 3
## A map with more or less closed ground than this, as a share, is thrown away.
@export var least_closed: float = 0.07
@export var most_closed: float = 0.32
## A map of which the Town Hall can be reached from less than this share is thrown away.
@export var least_reachable: float = 0.6
