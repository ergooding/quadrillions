## BuildingActions — what a type of building can be told to do, worked out from its parts.
## The HUD makes a button of each, and main.gd carries them out, by their type:
##   UnitData        train one
##   BuildingData    upgrade to that
##   ImprovementData make one thing about it better
##   TechData        research it
##   DecreeData      decree it
##   ShipmentData    launch it
##   CommandData     repair, choose what to shoot at, or point where to gather or walk
##   ActionPage      open a page with more of these
## A page has room for eight (HUD.BUILD_SLOTS), and every letter on it must be different.
class_name BuildingActions
extends RefCounted

const REPAIR: CommandData = preload("res://resources/command_data/repair.tres")
const AIM: CommandData = preload("res://resources/command_data/aim.tres")
const RALLY: CommandData = preload("res://resources/command_data/rally.tres")
const WALK: CommandData = preload("res://resources/command_data/walk.tres")

## Names of the branches of the tech tree, with their letter and what they are about.
const BRANCHES: Dictionary = {
	TechData.Branch.FORTIFICATION: ["fortification", "Fortification", "F", "Better towers, and new kinds of them."],
	TechData.Branch.FLESH: ["flesh", "Flesh", "L", "New abominations, and better ones."],
	TechData.Branch.SETTLEMENT: ["settlement", "Settlement", "S", "A richer settlement, and the way to orbit."],
}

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


static func _make(data: BuildingData) -> Array[EntityData]:
	var result: Array[EntityData] = []
	var train := TrainAbility.of(data)
	if train != null:
		result.append_array(train.units)
	result.append_array(data.upgrades)
	result.append_array(data.improvements)
	var research := ResearchAbility.of(data)
	if research != null and not research.tree.has_pages:
		result.append_array(research.tree.techs)
	elif research != null:
		for branch: TechData.Branch in BRANCHES:
			var about: Array = BRANCHES[branch]
			result.append(ActionPage.create(
				about[0], about[1], about[2], about[3], research.tree.in_branch(branch)
			))
	var govern := GovernAbility.of(data)
	if govern != null:
		result.append(ActionPage.create(
			"government", "Government", "G", "Policies that stay in force, and orders that help at once.",
			govern.decrees
		))
	var orbit := OrbitAbility.of(data)
	if orbit != null:
		for is_up: bool in [true, false]:
			var shipments := CARGO.map(func(type: String) -> ShipmentData:
				return ShipmentData.create(type, orbit.capacity, is_up))
			result.append(ActionPage.create(
				"orbit_up" if is_up else "orbit_down",
				"Send to orbit" if is_up else "Bring down from orbit",
				"U" if is_up else "D",
				"Move resources to the faction's stockpile." if is_up
				else "Take resources out of the faction's stockpile.",
				shipments
			))
	if MoveAbility.of(data) != null:
		result.append(WALK)
	if AttackAbility.of(data) != null:
		result.append(AIM)
	result.append(REPAIR)
	if train != null:
		result.append(RALLY)
	return result
