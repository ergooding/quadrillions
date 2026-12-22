## Economy — autoload singleton.
## Keeps the player's resources, and pays out what buildings bring in.
## Amounts are passed around as dictionaries of resource id -> amount.
##
## Supplies work differently from the rest: they are not spent but set a limit
## on the population. Nothing uses them until there is a population.
extends Node

## Emitted whenever anything shown about the resources may have changed.
signal changed

const MONEY := "money"
const STONE := "stone"
const TIMBER := "timber"
const SUPPLIES := "supplies"
const ORGANIC := "organic"

## Every resource, in the order shown to the player.
const NAMES: Dictionary = {
	MONEY: "Money",
	STONE: "Stone",
	TIMBER: "Timber",
	SUPPLIES: "Supplies",
	ORGANIC: "Organic material",
}


## A placed building that brings something in.
class Producer:
	var data: BuildingData
	var cell: Vector2i
	var time_left: float
	var worked_cells: int = 0


## Deposits on this map, as cell -> resource id.
var deposits: Dictionary = {}

## How much of the supplies the population takes up.
var supplies_used: int = 0

var _amounts: Dictionary = {}
var _supplies_total: int = 0
var _producers: Dictionary = {}   # building node -> Producer, oldest first
var _claimed: Dictionary = {}     # deposit cell -> true, if a building works it


func _ready() -> void:
	BuildGrid.building_registered.connect(_on_building_registered)
	BuildGrid.building_unregistered.connect(_on_building_unregistered)


## Start a run on a map. Call before anything is placed.
func begin(map: MapData) -> void:
	reset()
	deposits = map.deposit_cells()
	add(map.starting_amounts)


## Forget the current run. Called before the scene is reloaded.
func reset() -> void:
	deposits = {}
	supplies_used = 0
	_amounts.clear()
	_supplies_total = 0
	_producers.clear()
	_claimed.clear()
	changed.emit()


func _process(delta: float) -> void:
	for producer: Producer in _producers.values():
		producer.time_left -= delta
		if producer.time_left <= 0.0:
			producer.time_left += producer.data.income_interval
			add(_income(producer.data, producer.worked_cells))


# ---------------------------------------------------------------------------
# Amounts
# ---------------------------------------------------------------------------

## How much is in store. For supplies, how much population can be supported.
func amount(type: String) -> int:
	return _supplies_total if type == SUPPLIES else _amounts.get(type, 0)


func add(amounts: Dictionary) -> void:
	for type: String in amounts:
		if not NAMES.has(type):
			push_error("Economy: there is no resource called \"%s\"" % type)
		elif type == SUPPLIES:
			_supplies_total += amounts[type]
		else:
			_amounts[type] = _amounts.get(type, 0) + amounts[type]
	changed.emit()


func can_afford(cost: Dictionary) -> bool:
	return missing(cost).is_empty()


## A cost, several times over.
func multiply(cost: Dictionary, count: int) -> Dictionary:
	var result: Dictionary = {}
	for type: String in cost:
		result[type] = cost[type] * count
	return result


## Two sets of amounts added together.
func sum(first: Dictionary, second: Dictionary) -> Dictionary:
	var result := first.duplicate()
	for type: String in second:
		result[type] = result.get(type, 0) + second[type]
	return result


## Names of the resources there is not enough of to pay a cost.
func missing(cost: Dictionary) -> PackedStringArray:
	var result := PackedStringArray()
	for type: String in cost:
		if _amounts.get(type, 0) < cost[type]:
			result.append(display_name(type).to_lower())
	return result


## Pay a cost in full, or return false and take nothing.
func try_spend(cost: Dictionary) -> bool:
	if not can_afford(cost):
		return false
	for type: String in cost:
		_amounts[type] -= cost[type]
	changed.emit()
	return true


func display_name(type: String) -> String:
	return NAMES.get(type, type)


## Amounts as text, such as "30 money, 20 timber".
func describe(amounts: Dictionary) -> String:
	var parts := PackedStringArray()
	for type: String in NAMES:
		if amounts.has(type):
			parts.append("%d %s" % [amounts[type], display_name(type).to_lower()])
	return ", ".join(parts)


# ---------------------------------------------------------------------------
# Income
# ---------------------------------------------------------------------------

## What a placed building brings in every income_interval.
func income_of(building: Node3D) -> Dictionary:
	var producer: Producer = _producers.get(building)
	return {} if producer == null else _income(producer.data, producer.worked_cells)


## What a building would bring in if it were placed at a cell.
func income_at(data: BuildingData, cell: Vector2i) -> Dictionary:
	return _income(data, _workable_cells(data, cell).size())


func _income(data: BuildingData, worked_cells: int) -> Dictionary:
	var result := data.income.duplicate()
	if worked_cells > 0:
		result[data.extracts] = result.get(data.extracts, 0) + worked_cells * data.extract_per_cell
	return result


## Deposit cells a building at a cell could collect from: in reach, not built
## over, and not already worked by another building.
func _workable_cells(data: BuildingData, cell: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if data.extracts == "":
		return result
	var footprint := Rect2i(cell, data.footprint)
	var area := footprint.grow(data.extract_reach)
	for x: int in range(area.position.x, area.end.x):
		for y: int in range(area.position.y, area.end.y):
			var at := Vector2i(x, y)
			if (
				deposits.get(at, "") == data.extracts and not footprint.has_point(at)
				and not _claimed.has(at) and not BuildGrid.is_occupied(at)
			):
				result.append(at)
	return result


## Divide the deposits among the buildings that collect from them. Where two
## reach the same cell, the older building gets it.
func _assign_deposits() -> void:
	_claimed.clear()
	for producer: Producer in _producers.values():
		var cells := _workable_cells(producer.data, producer.cell)
		producer.worked_cells = cells.size()
		for cell: Vector2i in cells:
			_claimed[cell] = true


func _on_building_registered(building: Node3D, data: BuildingData, cell: Vector2i) -> void:
	_supplies_total += data.supplies_provided
	if not data.income.is_empty() or data.extracts != "":
		var producer := Producer.new()
		producer.data = data
		producer.cell = cell
		producer.time_left = data.income_interval
		_producers[building] = producer
	# Any building can cover a deposit.
	_assign_deposits()
	changed.emit()


func _on_building_unregistered(building: Node3D, data: BuildingData) -> void:
	_supplies_total -= data.supplies_provided
	_producers.erase(building)
	_assign_deposits()
	changed.emit()
