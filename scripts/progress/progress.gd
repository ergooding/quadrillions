## Progress — autoload singleton.
## What the player has unlocked in this run, and the bonuses that apply. Research and
## Government change it; everything that builds, trains or fights asks it.
extends Node

## Emitted when a technology is known or a bonus has changed.
signal changed
## Emitted when every unit of a type has got better.
signal unit_upgraded(unit_id: String)
## Emitted when the faction has other assets, so that parts of any type may differ. In a run that
## goes on only debug mode does that. Whoever keeps a part of something that stands takes it anew.
signal assets_changed

## Every type of building of this run, to say where something is researched. Set by main.gd.
var building_types: Array[BuildingData] = []

## True if nothing has to be researched, built or upgraded first. For DebugMode.
var is_open: bool = false:
	set(value):
		is_open = value
		changed.emit()

var _known: Dictionary = {}     # id of a technology -> TechData
## What the faction has kept from other worlds. See bring.
var _kept: Array[TechData] = []
var _bonuses: Dictionary = {}   # whoever gives them, such as a TechData -> Array of StatBonus
var _factors: Dictionary = {}   # StatBonus.Stat -> all of its factors multiplied
var _upgrades: Dictionary = {}  # id of a type of unit -> Array of UnitUpgradeData
## What every type can do now, once somebody asked: EntityData -> Array of Ability.
var _parts: Dictionary = {}

## What the faction brings along from the campaign: doctrines, small modifiers and infrastructure.
var assets: Array[FactionAsset] = []
var _changes: Array[TypeChange] = []
## What they change about the world itself, added up. Never null.
var creed := Creed.new()


## Forget the current run. Called before the scene is changed.
func reset() -> void:
	is_open = false
	_known.clear()
	_kept.clear()
	_bonuses.clear()
	_factors.clear()
	_upgrades.clear()
	_parts.clear()
	assets.clear()
	_changes.clear()
	creed = Creed.new()
	changed.emit()


# ---------------------------------------------------------------------------
# Technologies
# ---------------------------------------------------------------------------

func learn(tech: TechData) -> void:
	if knows(tech.id):
		return
	_known[tech.id] = tech
	if tech is UnitUpgradeData:
		var upgrade := tech as UnitUpgradeData
		_upgrades[upgrade.unit] = upgrades_of(upgrade.unit) + [upgrade]
		_parts.clear()
		unit_upgraded.emit(upgrade.unit)
	set_bonuses(tech, tech.bonuses)


func knows(id: String) -> bool:
	return _known.has(id)


## Know technologies from the start that the faction has kept. One that needs a level of the
## Town Hall waits for it, so that nothing gets around that.
func bring(techs: Array[TechData]) -> void:
	_kept = techs.duplicate()
	learn_kept()


## Learn those that nothing stands in the way of any more, and return them.
func learn_kept() -> Array[TechData]:
	var result: Array[TechData] = []
	for tech: TechData in _kept:
		if not knows(tech.id) and tech.missing().is_empty() and problem(tech) == "":
			learn(tech)
			result.append(tech)
	return result


## Every technology that is known, the first one first.
func known() -> Array[TechData]:
	var result: Array[TechData] = []
	result.assign(_known.values())
	return result


func known_count() -> int:
	return _known.size()


## Why something can't be built, trained or upgraded to yet, or "".
func problem(data: EntityData) -> String:
	if level_problem(data.needs_level) != "":
		return level_problem(data.needs_level)
	if building_problem(data.needs_building) != "":
		return building_problem(data.needs_building)
	return tech_problem(data.needs_tech)


## The same for what needs a building that stands, which may be null.
func building_problem(needed: BuildingData) -> String:
	if needed != null and not is_open and not BuildGrid.buildings_by_age().any(
		func(building: Node3D) -> bool:
			return building.get_meta("building_data") == needed and (
				not BuildGrid.is_site(building))):
		return "Build a %s first." % needed.display_name
	return ""


## The same for what needs a level of the Town Hall.
func level_problem(level: int) -> String:
	if is_open:
		return ""
	var hall := BuildGrid.get_unique("town_hall")
	if level > (0 if hall == null else hall_level(hall)):
		return "Upgrade the Town Hall to level %d first." % level
	return ""


## How many different elements towers can have at once.
func element_slots() -> int:
	var hall := BuildGrid.get_unique("town_hall")
	var govern := null if hall == null else GovernAbility.of(hall.get_meta("building_data"))
	return 0 if govern == null else govern.element_slots


static func hall_level(hall: Node3D) -> int:
	var govern := GovernAbility.of(hall.get_meta("building_data"))
	return 0 if govern == null else govern.level


## The same for what needs a technology, which may be null.
func tech_problem(tech: TechData) -> String:
	if tech == null or is_open or knows(tech.id):
		return ""
	var place := place_of(tech)
	if place != null:
		return "Research %s at the %s first." % [tech.display_name, place.display_name]
	return "Research %s first." % tech.display_name


## The type of building that researches a technology, or null.
func place_of(tech: TechData) -> BuildingData:
	for building: BuildingData in building_types:
		var research := ResearchAbility.of(building)
		if research != null and research.tree != null and tech in research.tree.techs:
			return building
	return null


# ---------------------------------------------------------------------------
# Upgrades of units
# ---------------------------------------------------------------------------

## The upgrades of a type of unit that were made in this run, the first one first.
func upgrades_of(unit_id: String) -> Array:
	return _upgrades.get(unit_id, [])


## What a type of unit or building can do now, with its upgrades and what the faction has.
## Without any that is what its data file says.
func parts_of(data: EntityData) -> Array[Ability]:
	if _changes.is_empty() and not _upgrades.has(data.id):
		return data.abilities
	if not _parts.has(data):
		var parts := data.abilities
		if data is UnitData:
			for upgrade: UnitUpgradeData in upgrades_of(data.id):
				parts = upgrade.improve(parts)
		var wanted := _changes.filter(func(change: TypeChange) -> bool: return change.is_for(data))
		_parts[data] = parts if wanted.is_empty() else TypeChange.improve(parts, wanted)
	return _parts[data]


## What to multiply the health of a type of unit with, bonuses for all units left out.
func health_factor_of(data: UnitData) -> float:
	var result := 1.0
	for upgrade: UnitUpgradeData in upgrades_of(data.id):
		result *= upgrade.health_factor
	return result


# ---------------------------------------------------------------------------
# Bonuses
# ---------------------------------------------------------------------------

## Take on what the faction has, in place of what it had before. main.gd does this before anything
## stands, and DebugMode at any time.
func bring_assets(brought: Array[FactionAsset]) -> void:
	for asset: FactionAsset in assets:
		set_bonuses(asset, [])
	assets = brought.duplicate()
	_changes.clear()
	_parts.clear()
	creed = Creed.new()
	for asset: FactionAsset in assets:
		_changes.append_array(asset.changes)
		if asset.creed != null:
			creed.add(asset.creed, asset.picks)
	for asset: FactionAsset in assets:
		set_bonuses(asset, asset.bonuses)
	changed.emit()
	assets_changed.emit()


## The bonuses from one source, in place of what it gave before. None takes them away.
func set_bonuses(source: Variant, bonuses: Array[StatBonus]) -> void:
	if bonuses.is_empty():
		_bonuses.erase(source)
	else:
		_bonuses[source] = bonuses
	_factors.clear()
	for given: Array in _bonuses.values():
		for bonus: StatBonus in given:
			_factors[bonus.stat] = _factors.get(bonus.stat, 1.0) * bonus.factor
	changed.emit()


## What to multiply a number with.
func factor(stat: StatBonus.Stat) -> float:
	return _factors.get(stat, 1.0)


## The same if a source gave these bonuses in place of its own, to show what a choice would do.
func factor_with(stat: StatBonus.Stat, source: Variant, bonuses: Array[StatBonus]) -> float:
	var result := 1.0
	for other: Variant in _bonuses:
		if not is_same(other, source):
			result *= _factor_in(_bonuses[other], stat)
	return result * _factor_in(bonuses, stat)


## Where the bonuses to a number come from, such as "Rationing +25%".
func sources_of(stat: StatBonus.Stat) -> PackedStringArray:
	var result := PackedStringArray()
	for source: Variant in _bonuses:
		var share := _factor_in(_bonuses[source], stat)
		if share != 1.0:
			# The shortage of supplies has no data file.
			var title: String = source.get("display_name") if source is Object else str(source).capitalize()
			result.append("%s %s" % [title, StatBonus.percent(share)])
	return result


static func _factor_in(bonuses: Array, stat: StatBonus.Stat) -> float:
	var result := 1.0
	for bonus: StatBonus in bonuses:
		if bonus.stat == stat:
			result *= bonus.factor
	return result


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

## The technologies that are known, the first one first. Whoever gives bonuses saves them.
func save() -> Array[String]:
	return SaveLinks.paths_of(_known.values())


func restore(saved: Array) -> void:
	for tech: TechData in SaveLinks.all_at(saved):
		if tech != null:   # it may have left the game since
			learn(tech)
