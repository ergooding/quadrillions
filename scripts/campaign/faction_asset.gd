## FactionAsset — something the faction has for the rest of a campaign, and that helps every
## expedition: a doctrine that it picked, or infrastructure on a world that it holds.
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
