## UnitData — resource describing one type of unit the player can train.
## Add a type by creating a .tres in res://resources/unit_data/ and listing it in
## the TrainAbility of a building's data file. No code changes needed.
class_name UnitData
extends EntityData

## It can't be trained for now and the handbook leaves it out, but saved games with it still work.
@export var is_retired: bool = false

## Seconds it takes to train.
@export var train_time: float = 10.0

## How many it consists of. They are ordered as one, share max_health, and each of them
## attacks. With more than one it is a squad; see Squad.
@export var members: int = 1

## How much of the supplies it takes up for as long as it lives.
@export var population: int = 1

## It goes after enemies that come this close to its post. One with a BlockAbility only
## does so on its way.
@export var guard_range: float = 8.0

## Without anything else to fight, it goes after whoever hurt it, up to so many seconds after that
## one's last hit. 0 never does.
@export var strikes_back_for: float = 5.0

## So many natives of a wave leave their way at once to go after one that doesn't close the way.
## For one that does, BlockAbility.holds counts. See Holding.
@export var draws: int = 2

## Seconds for one round of its work, such as building or felling, as its model shows it.
@export var work_round: float = 0.56

## Radius of its body, and of the capsule it is without a model.
@export var radius: float = 0.35

## Its upgrades, and the id of the building that researches them, or "" for where it is trained.
@export var upgrades: Array[UnitUpgradeData] = []
@export var upgrades_at: String = ""

## No unit has more than this share of the health of a wall: walls must be stronger than units.
const MOST_OF_WALL: float = 0.95

static var _wall: BuildingData = null


## True for vehicles and giants, which take up several cells.
func is_large() -> bool:
	var move := MoveAbility.of(self)
	return move != null and move.travel != null and move.travel.width > 1


## With the upgrades of this run.
func find_ability(kind: Script) -> Ability:
	for ability: Ability in Progress.parts_of(self):
		if is_instance_of(ability, kind):
			return ability
	return null


## With the upgrades and bonuses of now.
func full_health() -> float:
	return capped(
		max_health * Progress.health_factor_of(self) * Progress.factor(StatBonus.Stat.UNIT_HEALTH))


## No unit is as tough as a wall, whatever it has going for it.
static func capped(health: float) -> float:
	if _wall == null:
		_wall = load("res://resources/building_data/wall.tres")
	return minf(health, _wall.full_health() * MOST_OF_WALL)


func _can_live() -> bool:
	return true
