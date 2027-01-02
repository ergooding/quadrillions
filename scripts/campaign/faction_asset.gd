## FactionAsset — something the faction has for the rest of a campaign, and that helps every
## expedition: a doctrine that it picked, a small modifier that came with one, or infrastructure on
## a world that it holds.
##
## A doctrine is a rule of its own and is only picked once. A small modifier can come up again, and
## adds up; see at_pick.
class_name FactionAsset
extends Resource

## What a doctrine or modifier is about. It only sorts them.
enum School { NONE, ORDNANCE, MASONRY, FLESH, LEDGER }

const SCHOOL_NAMES: Array[String] = ["", "Ordnance", "Masonry", "Flesh", "Ledger"]

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var school: School = School.NONE

## What infrastructure costs, out of the stockpile in orbit. Doctrines are free.
@export var cost: Dictionary = {}

@export_group("The rule")
## What a doctrine or modifier does, as a sentence without its period. {0} and so on stand for the
## amounts, which grow with every pick.
@export_multiline var rule: String = ""
@export var amounts: PackedFloat32Array = []
## What it changes about types of buildings and units, and about the world itself.
@export var changes: Array[TypeChange] = []
@export var creed: Creed = null
## The types it is about, by id, besides those that it changes. Their panel names it.
@export var is_about: PackedStringArray = []
@export var is_about_towers: bool = false
## The elements that it needs. The upgrades of towers to them name it.
@export var elements: Array[Element] = []
## How often it can be picked.
@export var most_picks: int = 1

@export_group("On expeditions")
@export var bonuses: Array[StatBonus] = []
## They land with every expedition.
@export var units: Array[UnitData] = []
## The strength of the natives is multiplied by this.
@export var danger_factor: float = 1.0
## How much more of each resource an expedition can take along.
@export var cargo: int = 0

@export_group("In the sector")
## What the world that has it brings in is multiplied by this.
@export var yield_factor: float = 1.0

## How often it was picked. Only copies made by at_pick have more than 1.
var picks: int = 1
## The data file that such a copy was made from.
var _origin: String = ""


## What it is after so many picks: every change so many times over.
func at_pick(number: int) -> FactionAsset:
	number = mini(number, most_picks)
	if number <= 1:
		return self
	var result := duplicate() as FactionAsset
	result.picks = number
	result._origin = resource_path
	var more: Array[TypeChange] = []
	for change: TypeChange in changes:
		more.append(change.times(number))
	result.changes = more
	return result


## The data file it comes from, for saving.
func original() -> FactionAsset:
	return load(_origin) as FactionAsset if _origin != "" else self


## True if it changes how a type of building or unit works.
func touches(data: EntityData) -> bool:
	return data.id in is_about or (
		is_about_towers and data is BuildingData and (data as BuildingData).is_tower()
	) or changes.any(func(change: TypeChange) -> bool: return change.is_for(data))


## The rule with its amounts, or "".
func rule_text() -> String:
	return rule.format(_amounts_now())


## What a rule about two elements asks for, or "". See GovernAbility.element_slots.
func needs_text() -> String:
	if elements.size() < 2:
		return ""
	return "Needs %s: Town Hall III, a Citadel or a Governor's Palace if both are on towers." % (
		" and ".join(elements.map(
			func(element: Element) -> String: return element.display_name.to_lower())))


## Only its first amount, such as "16%".
func amount_text() -> String:
	if amounts.is_empty():
		return ""
	var after := rule.get_slice("{0}", 1)
	return _amounts_now()[0] + (
		"%" if after.begins_with("%") else " s" if after.begins_with(" s") else "")


func _amounts_now() -> Array[String]:
	var result: Array[String] = []
	for amount: float in amounts:
		result.append(str(snappedf(amount * picks, 0.01)).trim_suffix(".0"))
	return result


## Everything it gives and takes, apart from its cost.
func effects() -> Array[EffectLine]:
	var result: Array[EffectLine] = []
	if rule != "":
		result.append(EffectLine.new(rule_text(), true))
	for bonus: StatBonus in bonuses:
		result.append(EffectLine.new(bonus.describe(), bonus.is_gain()))
	if not units.is_empty():
		result.append(EffectLine.new(
			"start with %d x %s" % [units.size(), units[0].display_name], true))
	if danger_factor != 1.0:
		result.append(EffectLine.new(
			"%s locals" % StatBonus.percent(danger_factor), danger_factor < 1.0))
	if cargo != 0:
		result.append(EffectLine.new("%+d cargo of each kind" % cargo, cargo > 0))
	if yield_factor != 1.0:
		result.append(EffectLine.new("%s yield" % StatBonus.percent(yield_factor), yield_factor > 1.0))
	return EffectLine.gains_first(result)


## Everything it does, in words.
func effect_text() -> String:
	return EffectLine.describe_all(effects())
