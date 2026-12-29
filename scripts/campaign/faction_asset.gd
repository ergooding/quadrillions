## FactionAsset — something the faction has for the rest of a campaign, and that helps every
## expedition: a doctrine that it picked, or infrastructure on a world that it holds.
##
## A doctrine can be picked more than once. What it gives grows with every pick, and what it
## takes stays the same; see at_pick.
class_name FactionAsset
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""

## What infrastructure costs, out of the stockpile in orbit. Doctrines are free.
@export var cost: Dictionary = {}

@export_group("On expeditions")
@export var bonuses: Array[StatBonus] = []
## They land with every expedition.
@export var units: Array[UnitData] = []
## Known from the start.
@export var techs: Array[TechData] = []
## The strength of the natives is multiplied by this.
@export var danger_factor: float = 1.0
## How much more of each resource an expedition can take along.
@export var cargo: int = 0

@export_group("In the sector")
## What held worlds bring in is multiplied by this. For infrastructure, only that of its own
## world.
@export var yield_factor: float = 1.0


@export_group("")
## How often it can be picked, if it is a doctrine with something that grows.
@export var most_picks: int = 3

## How often it was picked. Only copies made by at_pick have more than 1.
var picks: int = 1
## The data file that such a copy was made from.
var _origin: String = ""


## What it is after so many picks. Its name then says so, such as "Free Trade II".
func at_pick(number: int) -> FactionAsset:
	if number <= 1 or not can_grow():
		return self
	var result := duplicate() as FactionAsset
	result.picks = number
	result._origin = resource_path
	result.display_name = "%s %s" % [display_name, "I".repeat(number)]
	result.bonuses = StatBonus.deepen_all(bonuses, number)
	# The copy shares its lists with the original, so it needs new ones.
	var more: Array[UnitData] = []
	for i: int in range(number):
		more.append_array(units)
	result.units = more
	if danger_factor < 1.0:
		result.danger_factor = 1.0 + (danger_factor - 1.0) * number
	if yield_factor > 1.0:
		result.yield_factor = 1.0 + (yield_factor - 1.0) * number
	if cargo > 0:
		result.cargo = cargo * number
	return result


## The data file it comes from, for saving.
func original() -> FactionAsset:
	return load(_origin) as FactionAsset if _origin != "" else self


## True if picking it again would give more.
func can_grow() -> bool:
	return (
		not units.is_empty() or danger_factor < 1.0 or yield_factor > 1.0 or cargo > 0
		or bonuses.any(func(bonus: StatBonus) -> bool: return bonus.is_gain()))


## Everything it gives and takes, apart from its cost.
func effects() -> Array[EffectLine]:
	var result: Array[EffectLine] = []
	for bonus: StatBonus in bonuses:
		result.append(EffectLine.new(bonus.describe(), bonus.is_gain()))
	if not units.is_empty():
		result.append(EffectLine.new(
			"start with %d x %s" % [units.size(), units[0].display_name], true))
	for tech: TechData in techs:
		result.append(EffectLine.new("start knowing %s" % tech.display_name, true))
	if danger_factor != 1.0:
		result.append(EffectLine.new(
			"%s natives" % StatBonus.percent(danger_factor), danger_factor < 1.0))
	if cargo != 0:
		result.append(EffectLine.new("%+d cargo of each kind" % cargo, cargo > 0))
	if yield_factor != 1.0:
		result.append(EffectLine.new("%s yield" % StatBonus.percent(yield_factor), yield_factor > 1.0))
	return EffectLine.gains_first(result)


## Everything it does, in words.
func effect_text() -> String:
	return EffectLine.describe_all(effects())
