## Orbit — moves resources between a run and the faction's stockpile, for the buildings with
## an OrbitAbility. Created by main.gd and added as a scene child (NOT an autoload).
##
## What was sent up is safe there, even if the world is lost. In a skirmish the stockpile
## starts empty and only lasts for the run.
class_name Orbit
extends Node

signal launched(building: Node3D)
signal delivered(building: Node3D, shipment: ShipmentData)

## What is in the stockpile, as resource id -> amount. Set by main.gd.
var stockpile: Dictionary = {}

## What was sent up in this run, less what was brought down, so that the same resources
## don't count twice.
var sent: Dictionary = {}

var _under_way: Dictionary = {}   # building node -> [ShipmentData, seconds left]


func _ready() -> void:
	# What is on board when a pad is lost, is lost as well.
	BuildGrid.building_unregistered.connect(func(building: Node3D, _data: BuildingData) -> void:
		_under_way.erase(building))


func _process(delta: float) -> void:
	for building: Node3D in _under_way.keys():
		_under_way[building][1] -= delta
		if _under_way[building][1] <= 0.0:
			var shipment: ShipmentData = _under_way[building][0]
			_under_way.erase(building)
			if shipment.is_up:
				stockpile[shipment.resource] = amount(shipment.resource) + shipment.amount
				sent[shipment.resource] = sent.get(shipment.resource, 0) + shipment.amount
			else:
				Economy.gain_from(building, {shipment.resource: shipment.amount})
			delivered.emit(building, shipment)


func amount(type: String) -> int:
	return stockpile.get(type, 0)


## Launch a shipment. Returns why that is not possible, or "".
func order(building: Node3D, shipment: ShipmentData) -> String:
	if is_busy(building):
		return "The rocket is back in %d seconds." % ceili(time_left(building))
	var ability := OrbitAbility.of(building.get_meta("building_data"))
	var cost := cost_of(ability, shipment)
	if not shipment.is_up and amount(shipment.resource) < shipment.amount:
		return "There is not enough %s in orbit." % Economy.display_name(shipment.resource).to_lower()
	var missing := Economy.missing(cost)
	if not Economy.try_spend(cost):
		return "Not enough %s for that launch." % " or ".join(missing)
	if not shipment.is_up:
		stockpile[shipment.resource] = amount(shipment.resource) - shipment.amount
		sent[shipment.resource] = sent.get(shipment.resource, 0) - shipment.amount
	_under_way[building] = [shipment, ability.interval]
	launched.emit(building)
	return ""


## What a launch takes from the settlement.
static func cost_of(ability: OrbitAbility, shipment: ShipmentData) -> Dictionary:
	if not shipment.is_up:
		return ability.fee
	return Economy.sum(ability.fee, {shipment.resource: shipment.amount})


func is_busy(building: Node3D) -> bool:
	return _under_way.has(building)


## The buildings whose rocket is gone.
func busy_buildings() -> Array:
	return _under_way.keys()


func shipment_of(building: Node3D) -> ShipmentData:
	return _under_way[building][0] if is_busy(building) else null


func time_left(building: Node3D) -> float:
	return _under_way[building][1] if is_busy(building) else 0.0


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

func save(links: SaveLinks) -> Dictionary:
	var under_way: Dictionary = {}
	for building: Node3D in _under_way:
		var shipment: ShipmentData = _under_way[building][0]
		under_way[links.number_of(building)] = [
			shipment.resource, shipment.amount, shipment.is_up, _under_way[building][1]]
	return {"stockpile": stockpile, "sent": sent, "under_way": under_way}


func restore(saved: Dictionary, links: SaveLinks) -> void:
	stockpile = saved["stockpile"]
	sent = saved["sent"]
	for number: int in saved["under_way"]:
		var row: Array = saved["under_way"][number]
		_under_way[links.building(number)] = [ShipmentData.create(row[0], row[1], row[2]), row[3]]
