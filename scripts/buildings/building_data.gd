## BuildingData — resource describing one building type.
## Add a type by creating a .tres in res://resources/building_data/ and listing it
## in main.gd. What it can do comes from its abilities.
class_name BuildingData
extends EntityData

## Pages of the build menu.
enum Category { CIVIC, MILITARY, DEFENSIVE }

## Page of the build menu it is on.
@export var category: Category = Category.CIVIC

## Footprint in grid cells (x = width, y = depth), with the front along the width. See turned
## for one that faces another way. What walks must be as wide as it is deep.
@export var footprint: Vector2i = Vector2i(1, 1)

## How much of the intelligence it takes up from when it is ordered for as long as it stands (towers).
@export var intelligence: int = 0

## Seconds of work it takes one worker to put it up. For the next level of a
## building, how long the upgrade takes; that needs no workers.
@export var build_time: float = 15.0

## What this building can be upgraded to, of which the player picks one. Empty for the last
## level. All levels have the same id and footprint, and the cost of each is the price of the
## upgrade.
@export var upgrades: Array[BuildingData] = []

## Buildings that can be placed on top of it, such as towers on a wall. It turns into that
## building, and keeps closing the way meanwhile. They must have the same footprint. Unlike the
## next levels they can also be placed on their own, for the same price.
@export var can_carry: Array[BuildingData] = []

## What can be made better about it, each on its own and in steps. Unlike with upgrades, the
## player can have all of them. See Improvements.
@export var improvements: Array[ImprovementData] = []

## Repairing it from nothing costs this share of all that was paid for it, or repair_cost if
## that has anything in it, and takes this many seconds.
@export var repair_share: float = 0.5
@export var repair_cost: Dictionary = {}
@export var repair_time: float = 20.0

## True if it is placed in lines and circles, which go over those that are there already
## (walls). See BuildingPlacer.Tool.
@export var is_drawn: bool = false

## True if the player goes on placing more of it after a click, until they stop. For what is
## built in numbers (towers). Otherwise that takes Shift. Doesn't matter with is_drawn.
@export var is_repeated: bool = false

## Natives also go for this building, as if it were so much farther away than it is, in cells
## of plain ground. So the higher, the longer the way to the Town Hall must be before they turn
## to it. Negative if they only attack it when it closes their way, like a wall. The Town Hall
## is always their goal.
@export var target_distance: float = 30.0

## True if only one may exist at a time (Town Hall).
@export var unique: bool = false


## True for what is built to close the way, and carries towers.
func is_wall() -> bool:
	return not can_carry.is_empty()


## True for what stands in the maze and shoots.
func is_tower() -> bool:
	return category == Category.DEFENSIVE and find_part(AttackAbility) != null


## With what the faction has changed about it.
func find_ability(kind: Script) -> Ability:
	for ability: Ability in Progress.parts_of(self):
		if is_instance_of(ability, kind):
			return ability
	return null


## How far away it seems to natives, as target_distance says, or less than 0 if they only attack it
## when it closes their way.
func lure() -> float:
	return -1.0 if StallAbility.of(self) != null else target_distance


## False if it stands right in the ground, without the dark slab that shows the cells of a building.
@export var has_slab: bool = true

## True if only one of all that have this may exist at a time (the last forms of the Juggernaut).
@export var is_only_one: bool = false


## The ways a building can face, as its front does, clockwise. Its "facing" is a place in this
## list. BuildGrid.facing_of tells that of a building.
const AHEAD: Array[Vector3] = [Vector3.BACK, Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT]


## The direction of the front.
static func ahead(facing: int) -> Vector3:
	return AHEAD[facing]


## How far a model is turned around Y.
static func angle_of(facing: int) -> float:
	return facing * -PI * 0.5


## The facing that is closest to a direction.
static func facing_towards(way: Vector3) -> int:
	return posmod(roundi(atan2(-way.x, way.z) / (PI * 0.5)), 4)


## The cells it takes up on the grid.
func turned(facing: int) -> Vector2i:
	return footprint if facing % 2 == 0 else Vector2i(footprint.y, footprint.x)


## True if it has a front that can face another way. Walls look the same from everywhere.
func has_front() -> bool:
	return not is_drawn


## True if the player can turn it. An elevator always has the cliff behind it.
func can_turn() -> bool:
	return has_front() and ElevatorAbility.of(self) == null


## The health of a building of this type when nothing is broken, with what the player has
## unlocked. Use this instead of max_health.
func full_health() -> float:
	if category == Category.DEFENSIVE:
		return max_health * Progress.factor(StatBonus.Stat.WALL_HEALTH)
	return max_health


## What a building has cost in all that was placed as this type and then upgraded
## to a later level.
func cost_up_to(level: BuildingData) -> Dictionary:
	var total := cost
	for data: BuildingData in _way_to(level):
		total = Economy.sum(total, data.cost)
	return total


## The upgrades from this level to a later one, or to what it carries, in order. Empty if it
## doesn't lead there.
func _way_to(level: BuildingData) -> Array[BuildingData]:
	for next: BuildingData in upgrades + can_carry:
		var way: Array[BuildingData] = [next]
		if next == level:
			return way
		var rest := next._way_to(level)
		if not rest.is_empty():
			way.append_array(rest)
			return way
	return []


## Every level that this one can become, near and far.
func later_levels() -> Array[BuildingData]:
	var result: Array[BuildingData] = []
	for next: BuildingData in upgrades:
		result.append(next)
		result.append_array(next.later_levels())
	return result
