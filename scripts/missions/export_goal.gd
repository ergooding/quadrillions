## ExportGoal — send resources to orbit with a Launch Pad.
class_name ExportGoal
extends MissionGoal

## Resource id -> amount. Worlds further out ask for less, see CampaignRecipe.shipping_by_ring.
@export var amounts: Dictionary = {}


func is_done(mission: Mission) -> bool:
	var wanted := wanted_at(mission.shipping)
	for type: String in wanted:
		if mission.orbit.sent.get(type, 0) < wanted[type]:
			return false
	return true


func status(mission: Mission) -> String:
	var parts := PackedStringArray()
	var wanted := wanted_at(mission.shipping)
	for type: String in wanted:
		parts.append("%d/%d %s" % [
			clampi(mission.orbit.sent.get(type, 0), 0, wanted[type]), wanted[type],
			Economy.display_name(type).to_lower()
		])
	return "To orbit: %s" % ", ".join(parts)


func brief(shipping: float = 1.0) -> String:
	return "Send %s to orbit with a Launch Pad." % Economy.describe(wanted_at(shipping))


## The amounts where only this share of them is asked for.
func wanted_at(shipping: float) -> Dictionary:
	var result: Dictionary = {}
	for type: String in amounts:
		result[type] = roundi(amounts[type] * shipping)
	return result
