## StatBonus — one number of the player's side that goes up or down, such as the damage of
## towers. Technologies, decrees and doctrines list these. Progress multiplies all that
## apply, and the system that uses the number asks it.
class_name StatBonus
extends Resource

## The numbers that can change. For a new one, add it here and to NAMES, and have the
## system that uses it ask Progress.factor.
enum Stat {
	TOWER_DAMAGE,
	UNIT_DAMAGE,
	UNIT_HEALTH,
	INCOME,
	EXTRACTION,
	SUPPLIES,
	BUILD_SPEED,
	TRAIN_SPEED,
	RESEARCH_SPEED,
	ORGANIC_LOOT,
	WALL_HEALTH,
	ELEVATOR_SPEED,
}

const NAMES: Dictionary = {
	Stat.TOWER_DAMAGE: "tower damage",
	Stat.UNIT_DAMAGE: "unit damage",
	Stat.UNIT_HEALTH: "unit health",
	Stat.INCOME: "money income",
	Stat.EXTRACTION: "stone and timber extraction",
	Stat.SUPPLIES: "supplies",
	Stat.BUILD_SPEED: "build speed",
	Stat.TRAIN_SPEED: "training speed",
	Stat.RESEARCH_SPEED: "research speed",
	Stat.ORGANIC_LOOT: "organic material from kills",
	Stat.WALL_HEALTH: "health of walls and towers",
	Stat.ELEVATOR_SPEED: "elevator speed",
}

@export var stat: Stat = Stat.TOWER_DAMAGE
## 1.2 is a fifth more, and 0.8 a fifth less.
@export var factor: float = 1.0


## Such as "+20% tower damage", or "+5 to 15% tower damage" if it can still grow to a factor.
func describe(grows_to: float = factor) -> String:
	var amount := percent(factor)
	if percent(grows_to) != amount:
		amount = "%s to %s" % [amount.trim_suffix("%"), percent(grows_to).trim_prefix("+")]
	return "%s %s" % [amount, NAMES[stat]]


## A factor as text, such as "+20%".
static func percent(value: float) -> String:
	return "%+d%%" % roundi((value - 1.0) * 100.0)


## Every number here is better when it is higher.
func is_gain() -> bool:
	return factor > 1.0


## The same bonus with its gain this many times as big. What it takes stays the same.
func deepened(times: float) -> StatBonus:
	if not is_gain() or times == 1.0:
		return self
	var result := StatBonus.new()
	result.stat = stat
	result.factor = 1.0 + (factor - 1.0) * times
	return result


## All of them deepened.
static func deepen_all(bonuses: Array[StatBonus], times: float) -> Array[StatBonus]:
	var result: Array[StatBonus] = []
	for bonus: StatBonus in bonuses:
		result.append(bonus.deepened(times))
	return result


## Several of them in words, or "".
static func describe_all(bonuses: Array[StatBonus]) -> String:
	var parts := PackedStringArray()
	for bonus: StatBonus in bonuses:
		parts.append(bonus.describe())
	return ", ".join(parts)
