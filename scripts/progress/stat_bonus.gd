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
}

const NAMES: Dictionary = {
	Stat.TOWER_DAMAGE: "tower damage",
	Stat.UNIT_DAMAGE: "unit damage",
	Stat.UNIT_HEALTH: "unit health",
	Stat.INCOME: "money income",
	Stat.EXTRACTION: "stone and timber extraction",
	Stat.SUPPLIES: "supplies",
	Stat.BUILD_SPEED: "building speed",
	Stat.TRAIN_SPEED: "training speed",
	Stat.RESEARCH_SPEED: "research speed",
	Stat.ORGANIC_LOOT: "organic material from kills",
	Stat.WALL_HEALTH: "health of walls and towers",
}

@export var stat: Stat = Stat.TOWER_DAMAGE
## 1.2 is a fifth more, and 0.8 a fifth less.
@export var factor: float = 1.0


## Such as "+20% tower damage".
func describe() -> String:
	return "%s %s" % [percent(factor), NAMES[stat]]


## A factor as text, such as "+20%".
static func percent(value: float) -> String:
	return "%+d%%" % roundi((value - 1.0) * 100.0)


## Every number here is better when it is higher.
func is_gain() -> bool:
	return factor > 1.0


## Several of them in words, or "".
static func describe_all(bonuses: Array[StatBonus]) -> String:
	var parts := PackedStringArray()
	for bonus: StatBonus in bonuses:
		parts.append(bonus.describe())
	return ", ".join(parts)
