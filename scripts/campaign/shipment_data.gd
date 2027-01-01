## ShipmentData — an action of a building with an OrbitAbility: send one resource up to the
## stockpile in orbit, or bring it down. BuildingActions makes one for each.
class_name ShipmentData
extends EntityData

## Letters of the resources.
const KEYS: Dictionary = {
	Economy.MONEY: "M", Economy.STONE: "S", Economy.TIMBER: "T", Economy.ORGANIC: "O",
}

var resource: String = ""
var amount: int = 0
var is_up: bool = true

## True for one that goes again and again: the action that puts it on the schedule of a building,
## and every shipment that leaves because of that.
var repeats: bool = false


static func create(p_resource: String, p_amount: int, up: bool) -> ShipmentData:
	var result := ShipmentData.new()
	result.resource = p_resource
	result.amount = p_amount
	result.is_up = up
	result.id = p_resource
	result.hotkey = KEYS.get(p_resource, "")
	result.display_name = "%s %d %s" % [
		"Send up" if up else "Bring down", p_amount, Economy.display_name(p_resource).to_lower()
	]
	return result


## The action that has a building send a resource up, or bring it down, for as long as it is on
## its schedule.
static func create_repeating(p_resource: String, p_amount: int, up: bool) -> ShipmentData:
	var result := create(p_resource, p_amount, up)
	result.repeats = true
	result.display_name = "Keep %s %d %s" % [
		"sending" if up else "bringing down", p_amount, Economy.display_name(p_resource).to_lower()]
	return result
