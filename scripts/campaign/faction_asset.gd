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
## They land with the settlers.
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


## Everything it does, in words.
func effect_text() -> String:
	var parts := PackedStringArray()
	if not bonuses.is_empty():
		parts.append(StatBonus.describe_all(bonuses))
	if not units.is_empty():
		parts.append("start with %d x %s" % [units.size(), units[0].display_name])
	for tech: TechData in techs:
		parts.append("start knowing %s" % tech.display_name)
	if danger_factor != 1.0:
		parts.append("%+d%% natives" % roundi((danger_factor - 1.0) * 100.0))
	if cargo != 0:
		parts.append("%+d cargo of each kind" % cargo)
	if yield_factor != 1.0:
		parts.append("%+d%% yield" % roundi((yield_factor - 1.0) * 100.0))
	var text := ", ".join(parts)
	return text.left(1).to_upper() + text.substr(1)
