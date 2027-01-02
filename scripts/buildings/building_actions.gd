## BuildingActions — what a type of building can be told to do, worked out from its parts.
## The HUD makes a button of each, and main.gd carries them out, by their type:
##   UnitData        train one
##   BuildingData    upgrade to that
##   ImprovementData make one thing about it better
##   TechData        research it, upgrades of units (UnitUpgradeData) too
##   ShipmentData    launch it, or keep launching it
##   CommandData     repair, choose what to shoot at, or point where to gather or walk,
##                   open the government, lower and raise it, or take its element out
##   ActionPage      open a page with more of these
## A page has room for eight (HUD.BUILD_SLOTS), and every letter on it must be different.
class_name BuildingActions
extends RefCounted

const REPAIR: CommandData = preload("res://resources/command_data/repair.tres")
const AIM: CommandData = preload("res://resources/command_data/aim.tres")
const RALLY: CommandData = preload("res://resources/command_data/rally.tres")
const WALK: CommandData = preload("res://resources/command_data/walk.tres")
const GOVERN: CommandData = preload("res://resources/command_data/govern.tres")
const LOWER: CommandData = preload("res://resources/command_data/lower.tres")
const RAISE: CommandData = preload("res://resources/command_data/raise.tres")
const LOWER_JOINED: CommandData = preload("res://resources/command_data/lower_joined.tres")
const NO_ELEMENT: CommandData = preload("res://resources/command_data/no_element.tres")
const RAISE_JOINED: CommandData = preload("res://resources/command_data/raise_joined.tres")

## Names of the branches of the tech tree, with their icon and letter.
const BRANCHES: Dictionary = {
	TechData.Branch.BALLISTICS: ["fortification", "Towers", "T"],
	TechData.Branch.FLESH: ["flesh", "Flesh", "L"],
	TechData.Branch.MASONRY: ["dressed_stone", "Masonry", "M"],
	TechData.Branch.ELEMENTS: ["elements", "Elements", "E"],
	TechData.Branch.SETTLEMENT: ["settlement", "Settlement", "S"],
}

## The same for improvements that share a slot (ImprovementData.slot), which are on a page together.
## What else is on that page comes last.
const SLOTS: Dictionary = {"element": ["elements", "Element", "E", [NO_ELEMENT]]}

## What can go to and from orbit. Supplies can't: they are a limit rather than a stock.
const CARGO: Array[String] = [Economy.MONEY, Economy.STONE, Economy.TIMBER, Economy.ORGANIC]

static var _known: Dictionary = {}   # BuildingData -> its actions, always the same objects


## In button order.
static func of(data: BuildingData) -> Array[EntityData]:
	if not _known.has(data):
		_known[data] = _make(data)
	return _known[data]


## For buildings of several types together.
static func common() -> Array[EntityData]:
	return [REPAIR]


## A page of upgrades for every unit that a building can upgrade, on the same pages as the units
## themselves.
static func _upgrade_pages(buttons: Array, building_id: String) -> Array[EntityData]:
	var result: Array[EntityData] = []
	for button: EntityData in buttons:
		if button is ActionPage:
			var page := button as ActionPage
			var inner := _upgrade_pages(page.entries, building_id)
			if not inner.is_empty():
				result.append(ActionPage.create(
					page.icon if page.icon != "" else page.id, page.display_name, page.hotkey, inner))
		elif (
				button is UnitData and not (button as UnitData).upgrades.is_empty()
				and (button as UnitData).upgrades_at in ["", building_id]):
			var page := ActionPage.create(
				button.id, button.display_name, button.hotkey, (button as UnitData).upgrades)
			page.icon = button.icon
			page.color = button.color
			result.append(page)
	return result


## Those that share a slot are on a page of their own.
static func _improvements_of(data: BuildingData) -> Array[EntityData]:
	var result: Array[EntityData] = []
	var slots: Dictionary = {}   # slot -> its improvements
	for what: ImprovementData in data.improvements:
		if what.slot == "":
			result.append(what)
		else:
			slots[what.slot] = slots.get(what.slot, []) + [what]
	for slot: String in slots:
		var about: Array = SLOTS[slot]
		result.append(ActionPage.create(about[0], about[1], about[2], slots[slot] + about[3]))
	return result


static func _make(data: BuildingData) -> Array[EntityData]:
	var result: Array[EntityData] = []
	var train := TrainAbility.of(data)
	if train != null:
		result.append_array(train.buttons())
	result.append_array(data.upgrades)
	result.append_array(_improvements_of(data))
	if train != null or ResearchAbility.of(data) != null:
		var units: Array = Handbook.files("unit_data").filter(func(unit: UnitData) -> bool:
			return unit.upgrades_at == data.id and not unit.is_retired)
		if train != null:
			units = train.buttons() + units.filter(
				func(unit: UnitData) -> bool: return unit not in train.units)
		var upgrades := _upgrade_pages(units, data.id)
		if not upgrades.is_empty():
			result.append(ActionPage.create(
				"unit_upgrades", "Unit upgrades", "U", upgrades))
	var research := ResearchAbility.of(data)
	if research != null and research.tree != null and not research.tree.has_pages():
		result.append_array(research.tree.techs)
	elif research != null and research.tree != null:
		for branch: TechData.Branch in research.tree.branches():
			var about: Array = BRANCHES[branch]
			result.append(ActionPage.create(
				about[0], about[1], about[2], research.tree.in_branch(branch)
			))
	if GovernAbility.of(data) != null:
		result.append(GOVERN)
	var orbit := OrbitAbility.of(data)
	if orbit != null:
		for is_up: bool in [true, false]:
			var shipments := CARGO.map(func(type: String) -> ShipmentData:
				return ShipmentData.create(type, orbit.capacity, is_up))
			result.append(ActionPage.create(
				"orbit_up" if is_up else "orbit_down",
				"Send to orbit" if is_up else "Bring down from orbit",
				"U" if is_up else "D",
				shipments
			))
		for is_up: bool in [true, false]:
			var repeating := CARGO.map(func(type: String) -> ShipmentData:
				return ShipmentData.create_repeating(type, orbit.capacity, is_up))
			result.append(ActionPage.create(
				"orbit_repeat" if is_up else "orbit_repeat_down",
				"Keep sending to orbit" if is_up else "Keep bringing down from orbit",
				"K" if is_up else "B",
				repeating
			))
	if MoveAbility.of(data) != null:
		result.append(WALK)
	if AttackAbility.of(data) != null:
		result.append(AIM)
	if LowerAbility.of(data) != null:
		result.append_array([LOWER, RAISE, LOWER_JOINED, RAISE_JOINED])
	result.append(REPAIR)
	if train != null:
		result.append(RALLY)
	return result
