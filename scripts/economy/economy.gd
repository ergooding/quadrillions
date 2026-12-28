## Economy — autoload singleton.
## Keeps the player's resources, and pays out what buildings bring in.
## Amounts are passed around as dictionaries of resource id -> amount.
##
## Supplies work differently from the rest: they are not spent but set a limit
## on the population. Training keeps count of the population.
extends Node

## Emitted whenever anything shown about the resources may have changed.
signal changed

const MONEY := "money"
const STONE := "stone"
const TIMBER := "timber"
const SUPPLIES := "supplies"
const ORGANIC := "organic"

## Seconds between payments of upkeep.
const UPKEEP_INTERVAL: float = 5.0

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
	var building: Node3D
	var data: BuildingData
	var cell: Vector2i
	## False while it walks. It collects nothing then.
	var is_standing: bool = true
	## Null if it has no such ability, and seconds until the next delivery.
	var income: IncomeAbility
	var income_left: float = 0.0
	var extract: ExtractAbility
	var extract_left: float = 0.0
	## Deposit cells it collects from.
	var worked_cells: int = 0
	## Fractions that weren't paid out yet, as resource id -> amount.
	var rest: Dictionary = {}


## How much of the supplies the population takes up.
var supplies_used: int = 0

## True if there wasn't enough for the last upkeep. Weapon makes those who need it hit less hard.
var is_unpaid: bool = false

var _map: MapData = null
var _amounts: Dictionary = {}
var _supplies_total: int = 0
var _felt_shortage: float = 0.0
var _unit_upkeep: Dictionary = {}      # resource id -> amount per minute
var _building_upkeep: Dictionary = {}
var _upkeep_left: float = UPKEEP_INTERVAL
var _upkeep_rest: Dictionary = {}      # resource id -> fraction that wasn't collected yet
var _producers: Dictionary = {}   # building node -> Producer, oldest first
var _claimed: Dictionary = {}     # deposit cell -> true, if a building works it
var _site_cells: Dictionary = {}  # unfinished building -> number of cells it will work


func _ready() -> void:
	changed.connect(_feel_shortage)
	Progress.changed.connect(func() -> void: changed.emit())
	BuildGrid.building_registered.connect(_on_building_registered)
	BuildGrid.building_unregistered.connect(_on_building_unregistered)
	BuildGrid.building_lifted.connect(_on_building_lifted)
	BuildGrid.building_settled.connect(_on_building_settled)
	BuildGrid.building_upgraded.connect(_on_building_upgraded)
	BuildGrid.site_added.connect(
		func(_building: Node3D, _data: BuildingData, _cell: Vector2i) -> void: _assign_deposits())
	BuildGrid.site_removed.connect(func(_building: Node3D) -> void: _assign_deposits())
	Terrain.cleared.connect(func(_cells: Array[Vector2i]) -> void: _assign_deposits())


## Start a run on a map. Call before anything is placed.
func begin(map: MapData) -> void:
	reset()
	_map = map
	add(map.recipe.starting_amounts)


## Forget the current run. Called before the scene is reloaded.
func reset() -> void:
	_map = null
	supplies_used = 0
	_amounts.clear()
	_supplies_total = 0
	_felt_shortage = 0.0
	is_unpaid = false
	_unit_upkeep = {}
	_building_upkeep = {}
	_upkeep_left = UPKEEP_INTERVAL
	_upkeep_rest = {}
	_producers.clear()
	_claimed.clear()
	_site_cells.clear()
	changed.emit()


func _process(delta: float) -> void:
	_upkeep_left -= delta
	if _upkeep_left <= 0.0:
		_upkeep_left += UPKEEP_INTERVAL
		_collect_upkeep()
	for producer: Producer in _producers.values():
		if producer.income != null:
			producer.income_left -= delta
			if producer.income_left <= 0.0:
				producer.income_left += producer.income.interval
				_pay(producer, income_of(producer.building), StatBonus.Stat.INCOME)
		if producer.extract != null:
			producer.extract_left -= delta
			if producer.extract_left <= 0.0:
				producer.extract_left += producer.extract.interval
				_pay(
					producer, _yield(producer.extract, producer.worked_cells),
					StatBonus.Stat.EXTRACTION
				)


# ---------------------------------------------------------------------------
# Amounts
# ---------------------------------------------------------------------------

## How much is in store. For supplies, how much population can be supported.
func amount(type: String) -> int:
	if type == SUPPLIES:
		return supplies_with(Progress.factor(StatBonus.Stat.SUPPLIES))
	return _amounts.get(type, 0)


## The supplies there would be with a bonus.
func supplies_with(factor: float) -> int:
	return floori(_supplies_total * factor)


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


## Say how much of the supplies the population takes up.
func set_supplies_used(used: int) -> void:
	if used != supplies_used:
		supplies_used = used
		changed.emit()


## How much of the population goes without supplies, from 0 to 1.
func shortage() -> float:
	if supplies_used == 0:
		return 0.0
	return clampf(1.0 - float(amount(SUPPLIES)) / supplies_used, 0.0, 1.0)


## Units work and fight worse while there are too few supplies for them, which can happen
## when a building or a policy is lost.
func _feel_shortage() -> void:
	var share := minf(shortage() * 2.0, 1.0)
	if share == _felt_shortage or _map == null:
		return
	_felt_shortage = share
	var bonuses: Array[StatBonus] = []
	for worst: StatBonus in _map.recipe.shortage if share > 0.0 else []:
		var bonus := StatBonus.new()
		bonus.stat = worst.stat
		bonus.factor = lerpf(1.0, worst.factor, share)
		bonuses.append(bonus)
	Progress.set_bonuses("shortage", bonuses)


## True if the supplies can support this much more population.
func can_support(population: int) -> bool:
	return supplies_used + population <= amount(SUPPLIES)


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
# Upkeep
# ---------------------------------------------------------------------------

## What all units and buildings cost to keep, per minute.
func upkeep() -> Dictionary:
	return sum(_unit_upkeep, _building_upkeep)


## Say what all units cost to keep, per minute.
func set_unit_upkeep(per_minute: Dictionary) -> void:
	if per_minute != _unit_upkeep:
		_unit_upkeep = per_minute
		changed.emit()


## Take the upkeep since the last time, or as much of it as there is. Nothing stays owed.
func _collect_upkeep() -> void:
	var due := upkeep()
	var is_short := false
	var has_paid := false
	for type: String in due:
		var exact: float = due[type] * UPKEEP_INTERVAL / 60.0 + _upkeep_rest.get(type, 0.0)
		var whole := floori(exact + 0.0001)
		var paid := mini(whole, _amounts.get(type, 0))
		_upkeep_rest[type] = exact - whole
		_amounts[type] = _amounts.get(type, 0) - paid
		is_short = is_short or paid < whole
		has_paid = has_paid or paid > 0
	if has_paid or is_short != is_unpaid:
		is_unpaid = is_short
		changed.emit()


# ---------------------------------------------------------------------------
# Income
# ---------------------------------------------------------------------------

## What a finished building brings in by itself at each delivery, before bonuses. Of a type
## with falloff, the oldest one brings in the most.
func income_of(building: Node3D) -> Dictionary:
	var producer: Producer = _producers.get(building)
	if producer == null or producer.income == null:
		return {}
	var share := 1.0
	for other: Producer in _producers.values():
		if other == producer:
			break
		if other.data.id == producer.data.id:
			share *= producer.income.falloff
	var result: Dictionary = {}
	for type: String in producer.income.amounts:
		result[type] = producer.income.amounts[type] * share
	return result


## Pay out amounts with their bonus. What is less than one whole waits for the next time.
func _pay(producer: Producer, amounts: Dictionary, stat: StatBonus.Stat) -> void:
	var whole: Dictionary = {}
	for type: String in amounts:
		var due: float = amounts[type] * Progress.factor(stat) + producer.rest.get(type, 0.0)
		whole[type] = floori(due + 0.0001)
		producer.rest[type] = due - whole[type]
	add(whole)


## What a placed building collects from deposits at each delivery, or will once it
## is finished.
func extracted_by(building: Node3D) -> Dictionary:
	if BuildGrid.is_site(building):
		var data: BuildingData = building.get_meta("building_data")
		return _yield(ExtractAbility.of(data), _site_cells.get(building, 0))
	var producer: Producer = _producers.get(building)
	return {} if producer == null else _yield(producer.extract, producer.worked_cells)


## What a building would collect from deposits if it were placed at a cell.
func extracted_at(data: BuildingData, cell: Vector2i) -> Dictionary:
	var free := _workable_cells(data, cell).filter(func(at: Vector2i) -> bool:
		return BuildGrid.site_at(at) == null)
	return _yield(ExtractAbility.of(data), free.size())


func _yield(extract: ExtractAbility, worked_cells: int) -> Dictionary:
	if extract == null or worked_cells == 0:
		return {}
	return {extract.resource: worked_cells * extract.per_cell}


## Deposit cells a building at a cell could collect from: in reach, not built
## over, and not already worked by another building.
func _workable_cells(data: BuildingData, cell: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var extract := ExtractAbility.of(data)
	if extract == null or _map == null:
		return result
	var footprint := Rect2i(cell, data.footprint)
	var area := footprint.grow(extract.reach)
	for x: int in range(area.position.x, area.end.x):
		for y: int in range(area.position.y, area.end.y):
			var at := Vector2i(x, y)
			if (
				_map.resource_at(at) == extract.resource and not footprint.has_point(at)
				and not _claimed.has(at) and not BuildGrid.is_occupied(at)
			):
				result.append(at)
	return result


## Divide the deposits among the buildings that collect from them. Where two
## reach the same cell, the older building gets it, and buildings that are not
## finished come last.
func _assign_deposits() -> void:
	_claimed.clear()
	for producer: Producer in _producers.values():
		var cells: Array[Vector2i] = []
		if producer.is_standing:
			cells = _workable_cells(producer.data, producer.cell)
		producer.worked_cells = cells.size()
		for cell: Vector2i in cells:
			_claimed[cell] = true
	_site_cells.clear()
	for building: Node3D in BuildGrid.sites():
		var data: BuildingData = building.get_meta("building_data")
		var cells := _workable_cells(data, BuildGrid.sites()[building])
		_site_cells[building] = cells.size()
		for cell: Vector2i in cells:
			_claimed[cell] = true


## A building came, went or changed: add up the upkeep of those that stand or walk.
func _change_upkeep(data: BuildingData, count: int) -> void:
	var ability := UpkeepAbility.of(data)
	if ability != null:
		_building_upkeep = sum(_building_upkeep, multiply(ability.per_minute, count))


func _on_building_registered(building: Node3D, data: BuildingData, cell: Vector2i) -> void:
	_change_upkeep(data, 1)
	var supplies := SuppliesAbility.of(data)
	if supplies != null:
		_supplies_total += supplies.amount
	var income := IncomeAbility.of(data)
	var extract := ExtractAbility.of(data)
	if income != null or extract != null:
		var producer := Producer.new()
		producer.building = building
		producer.data = data
		producer.cell = cell
		if income != null:
			producer.income = income
			producer.income_left = income.interval
		if extract != null:
			producer.extract = extract
			producer.extract_left = extract.interval
		_producers[building] = producer
	# Any building can cover a deposit.
	_assign_deposits()
	changed.emit()


func _on_building_upgraded(building: Node3D, old_data: BuildingData, data: BuildingData) -> void:
	_change_upkeep(old_data, -1)
	_change_upkeep(data, 1)
	var old_supplies := SuppliesAbility.of(old_data)
	var supplies := SuppliesAbility.of(data)
	_supplies_total += (
		(supplies.amount if supplies != null else 0)
		- (old_supplies.amount if old_supplies != null else 0)
	)
	# The next delivery comes when it would have, with the new amounts.
	if _producers.has(building):
		var producer: Producer = _producers[building]
		producer.data = data
		producer.income = IncomeAbility.of(data)
		producer.extract = ExtractAbility.of(data)
	_assign_deposits()
	changed.emit()


func _on_building_lifted(building: Node3D, _data: BuildingData) -> void:
	if _producers.has(building):
		_producers[building].is_standing = false
	_assign_deposits()
	changed.emit()


func _on_building_settled(building: Node3D, _data: BuildingData, cell: Vector2i) -> void:
	if _producers.has(building):
		_producers[building].is_standing = true
		_producers[building].cell = cell
	_assign_deposits()
	changed.emit()


func _on_building_unregistered(building: Node3D, data: BuildingData) -> void:
	_change_upkeep(data, -1)
	var supplies := SuppliesAbility.of(data)
	if supplies != null:
		_supplies_total -= supplies.amount
	_producers.erase(building)
	_assign_deposits()
	changed.emit()
