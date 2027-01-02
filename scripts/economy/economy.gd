## Economy — autoload singleton.
## Keeps the player's resources, and pays out what buildings bring in.
## Amounts are passed around as dictionaries of resource id -> amount.
##
## Supplies and intelligence work differently from the rest: they are not spent but set a limit,
## on the population and on the towers. Training keeps count of the population, and BuildingPlacer
## of the towers.
extends Node

## Emitted whenever anything shown about the resources may have changed.
signal changed
## Emitted when the player gets something from a spot on the ground. building is what it came
## from, or null.
signal gained(amounts: Dictionary, at: Vector3, building: Node3D)

const MONEY := "money"
const STONE := "stone"
const TIMBER := "timber"
const SUPPLIES := "supplies"
const ORGANIC := "organic"
const INTELLIGENCE := "intelligence"

## Limits, which are never spent or paid for anything.
const LIMITS: Array[String] = [SUPPLIES, INTELLIGENCE]

## Seconds between payments of upkeep.
const UPKEEP_INTERVAL: float = 5.0

## Every resource, in the order shown to the player.
const NAMES: Dictionary = {
	MONEY: "Money",
	STONE: "Stone",
	TIMBER: "Timber",
	SUPPLIES: "Supplies",
	INTELLIGENCE: "Intelligence",
	ORGANIC: "Organic material",
}


## A placed building that brings something in.
class Producer:
	var building: Node3D
	var data: BuildingData
	var income: IncomeAbility
	## Seconds until the next delivery.
	var income_left: float = 0.0
	## Fractions that weren't paid out yet, as resource id -> amount.
	var rest: Dictionary = {}


## How much of the supplies the population takes up.
var supplies_used: int = 0

## How much of the intelligence the towers take up, those included that are only ordered.
var intelligence_used: int = 0

## True if there wasn't enough for the last upkeep. Weapon makes those who need it hit less hard.
var is_unpaid: bool = false

## True if nothing costs anything, there is no upkeep and nothing has a limit. For DebugMode.
var is_free: bool = false:
	set(value):
		is_free = value
		is_unpaid = is_unpaid and not value
		changed.emit()

var _map: MapData = null
var _amounts: Dictionary = {}
var _supplies_total: int = 0
var _intelligence_total: int = 0
var _felt_shortage: float = 0.0
var _unit_upkeep: Dictionary = {}      # resource id -> amount per minute
var _building_upkeep: Dictionary = {}
var _upkeep_left: float = UPKEEP_INTERVAL
var _upkeep_rest: Dictionary = {}      # resource id -> fraction that wasn't collected yet
var _producers: Dictionary = {}   # building node -> Producer, oldest first
## Fractions of what was gathered that weren't added yet, as resource id -> amount.
var _delivery_rest: Dictionary = {}
## Seconds that money was held since the last interest. See Creed.
var _held_for: float = 0.0


func _ready() -> void:
	changed.connect(_feel_shortage)
	Progress.changed.connect(func() -> void: changed.emit())
	BuildGrid.building_registered.connect(_on_building_registered)
	BuildGrid.building_unregistered.connect(_on_building_unregistered)
	BuildGrid.building_upgraded.connect(_on_building_upgraded)


## Start a run on a map. Call before anything is placed.
func begin(map: MapData) -> void:
	reset()
	_map = map
	add(map.recipe.starting_amounts)


## Forget the current run. Called before the scene is reloaded.
func reset() -> void:
	_map = null
	is_free = false
	supplies_used = 0
	intelligence_used = 0
	_amounts.clear()
	_supplies_total = 0
	_intelligence_total = 0
	_felt_shortage = 0.0
	is_unpaid = false
	_unit_upkeep = {}
	_building_upkeep = {}
	_upkeep_left = UPKEEP_INTERVAL
	_upkeep_rest = {}
	_producers.clear()
	_delivery_rest.clear()
	_held_for = 0.0
	changed.emit()


func _process(delta: float) -> void:
	_upkeep_left -= delta
	if _upkeep_left <= 0.0:
		_upkeep_left += UPKEEP_INTERVAL
		_collect_upkeep()
	if Progress.creed.interest > 0.0 and _map != null:
		_held_for += delta
		if _held_for >= Progress.creed.interest_time:
			_held_for = 0.0
			_pay_interest()
	for producer: Producer in _producers.values():
		if producer.income != null:
			producer.income_left -= delta
			if producer.income_left <= 0.0:
				producer.income_left += producer.income.interval
				_pay(
					producer.building, income_of(producer.building), StatBonus.Stat.INCOME,
					producer.rest)


# ---------------------------------------------------------------------------
# Amounts
# ---------------------------------------------------------------------------

## How much is in store. For supplies, how much population can be supported, and for intelligence,
## how many towers.
func amount(type: String) -> int:
	if type == SUPPLIES:
		return supplies_with(Progress.factor(StatBonus.Stat.SUPPLIES))
	if type == INTELLIGENCE:
		return _intelligence_total
	return _amounts.get(type, 0)


## The supplies there would be with a bonus. Rounded, or a loss of a few percent would always
## cost a whole one.
func supplies_with(factor: float) -> int:
	return roundi(_supplies_total * factor)


func add(amounts: Dictionary) -> void:
	for type: String in amounts:
		if not NAMES.has(type):
			push_error("Economy: there is no resource called \"%s\"" % type)
		elif type in LIMITS:
			push_error("Economy: only buildings give %s" % type)
		else:
			_amounts[type] = _amounts.get(type, 0) + amounts[type]
	changed.emit()


## Add what a building gives, or gives back. It shows over the building.
func gain_from(building: Node3D, amounts: Dictionary) -> void:
	add(amounts)
	gained.emit(amounts, building.position, building)


## Add what a spot on the ground gives, such as a felled tree. It shows over the spot.
func gain_at(at: Vector3, amounts: Dictionary) -> void:
	add(amounts)
	gained.emit(amounts, at, null)


func can_afford(cost: Dictionary) -> bool:
	return missing(cost).is_empty()


## Say how much of the supplies the population takes up.
func set_supplies_used(used: int) -> void:
	if used != supplies_used:
		supplies_used = used
		changed.emit()


## Say how much of the intelligence the towers take up.
func set_intelligence_used(used: int) -> void:
	if used != intelligence_used:
		intelligence_used = used
		changed.emit()


## True if there is intelligence for this much more.
func can_think_for(more: int) -> bool:
	return more <= 0 or is_free or intelligence_used + more <= _intelligence_total


## The share of their damage that towers do. All of it, unless there is too little intelligence for
## them, such as after a Habitat was lost. Then they do as much together as those would that there
## is enough for.
func wits() -> float:
	if intelligence_used <= _intelligence_total or is_free:
		return 1.0
	return float(_intelligence_total) / intelligence_used


## How much of the population goes without supplies, from 0 to 1.
func shortage() -> float:
	if supplies_used == 0 or is_free:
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
	return is_free or supplies_used + population <= amount(SUPPLIES)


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
		if not is_free and _amounts.get(type, 0) < cost[type]:
			result.append(display_name(type).to_lower())
	return result


## Pay a cost in full, or return false and take nothing.
func try_spend(cost: Dictionary) -> bool:
	if not can_afford(cost):
		return false
	if is_free:
		return true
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
	return {} if is_free else sum(_unit_upkeep, _building_upkeep)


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
	return _income_after(producer.data, producer, Improvements.income_factor_of(building))


## What a building brings in a minute, bonuses included. Without a building, or for one that
## isn't finished, what the next one of the type would.
func income_per_minute(data: BuildingData, building: Node3D = null) -> Dictionary:
	var income := IncomeAbility.of(data)
	if income == null:
		return {}
	var amounts := income_of(building) if _producers.has(building) else _income_after(data, null, 1.0)
	for type: String in amounts:
		amounts[type] *= Progress.factor(StatBonus.Stat.INCOME) * 60.0 / income.interval
	return amounts


## The income of a type behind all of its kind that are older than last, or behind all there are
## if last is null.
func _income_after(data: BuildingData, last: Producer, factor: float) -> Dictionary:
	var income := IncomeAbility.of(data)
	var share := factor
	for other: Producer in _producers.values():
		if other == last:
			break
		if other.data.id == data.id:
			share *= income.falloff
	var result: Dictionary = {}
	for type: String in income.amounts:
		result[type] = income.amounts[type] * share
	return result


## Take in what a unit has gathered and brought to a node, with the bonus on extraction.
func deliver(node: Node3D, amounts: Dictionary) -> void:
	_pay(node, amounts, StatBonus.Stat.EXTRACTION, _delivery_rest)


## Pay out what a building brings in, with its bonus. What is less than one whole waits in
## rest for the next time.
func _pay(
	building: Node3D, amounts: Dictionary, stat: StatBonus.Stat, rest: Dictionary
) -> void:
	var whole: Dictionary = {}
	for type: String in amounts:
		var due: float = amounts[type] * Progress.factor(stat) + rest.get(type, 0.0)
		whole[type] = floori(due + 0.0001)
		rest[type] = due - whole[type]
	gain_from(building, whole)


## What the next interest on the money held would be.
func interest_due() -> int:
	return floori(minf(
		_amounts.get(MONEY, 0) * Progress.creed.interest, Progress.creed.interest_most))


func _pay_interest() -> void:
	var hall := BuildGrid.get_unique("town_hall")
	if hall != null and interest_due() > 0:
		gain_from(hall, {MONEY: interest_due()})


## A building came, went or changed: add up the upkeep of those that stand or walk.
func _change_upkeep(data: BuildingData, count: int) -> void:
	var ability := UpkeepAbility.of(data)
	if ability != null:
		_building_upkeep = sum(_building_upkeep, multiply(ability.per_minute, count))


## A building thinks for more or fewer towers than before.
func _change_intelligence(building: Node3D, by: int) -> void:
	_intelligence_total += by
	if by > 0:
		gained.emit({INTELLIGENCE: by}, building.position, building)


static func _intelligence_of(data: BuildingData) -> int:
	var ability := IntelligenceAbility.of(data)
	return ability.amount if ability != null else 0


## A building supports more or fewer supplies than before.
func _change_supplies(building: Node3D, by: int) -> void:
	var before := amount(SUPPLIES)
	_supplies_total += by
	if amount(SUPPLIES) > before:
		gained.emit({SUPPLIES: amount(SUPPLIES) - before}, building.position, building)


func _on_building_registered(building: Node3D, data: BuildingData, _cell: Vector2i) -> void:
	_change_upkeep(data, 1)
	var supplies := SuppliesAbility.of(data)
	if supplies != null:
		_change_supplies(building, supplies.amount)
	_change_intelligence(building, _intelligence_of(data))
	var income := IncomeAbility.of(data)
	if income != null:
		var producer := Producer.new()
		producer.building = building
		producer.data = data
		producer.income = income
		producer.income_left = income.interval
		_producers[building] = producer
	changed.emit()


func _on_building_upgraded(building: Node3D, old_data: BuildingData, data: BuildingData) -> void:
	_change_upkeep(old_data, -1)
	_change_upkeep(data, 1)
	var old_supplies := SuppliesAbility.of(old_data)
	var supplies := SuppliesAbility.of(data)
	_change_supplies(building, (
		(supplies.amount if supplies != null else 0)
		- (old_supplies.amount if old_supplies != null else 0)
	))
	_change_intelligence(building, _intelligence_of(data) - _intelligence_of(old_data))
	# The next delivery comes when it would have, with the new amounts.
	if _producers.has(building):
		var producer: Producer = _producers[building]
		producer.data = data
		producer.income = IncomeAbility.of(data)
	changed.emit()


func _on_building_unregistered(building: Node3D, data: BuildingData) -> void:
	_change_upkeep(data, -1)
	var supplies := SuppliesAbility.of(data)
	if supplies != null:
		_supplies_total -= supplies.amount
	_intelligence_total -= _intelligence_of(data)
	_producers.erase(building)
	changed.emit()


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

func save(links: SaveLinks) -> Dictionary:
	var producers: Dictionary = {}
	for producer: Producer in _producers.values():
		producers[links.number_of(producer.building)] = [producer.income_left, producer.rest]
	return {
		"amounts": _amounts, "is_unpaid": is_unpaid, "upkeep_left": _upkeep_left,
		"upkeep_rest": _upkeep_rest, "delivery_rest": _delivery_rest, "producers": producers,
		"held_for": _held_for,
	}


## Call it once all buildings stand and are paid for: what they give follows from them.
func restore(saved: Dictionary, links: SaveLinks) -> void:
	_amounts = saved["amounts"]
	is_unpaid = saved["is_unpaid"]
	_upkeep_left = saved["upkeep_left"]
	_upkeep_rest = saved["upkeep_rest"]
	_delivery_rest = saved["delivery_rest"]
	_held_for = saved.get("held_for", 0.0)
	for number: int in saved["producers"]:
		var producer: Producer = _producers.get(links.building(number))
		if producer != null:
			producer.income_left = saved["producers"][number][0]
			producer.rest = saved["producers"][number][1]
	changed.emit()
