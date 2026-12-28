## ExportGoal — send resources to orbit with a Launch Pad.
class_name ExportGoal
extends MissionGoal

## Resource id -> amount.
@export var amounts: Dictionary = {}


func is_done(mission: Mission) -> bool:
	for type: String in amounts:
		if mission.orbit.sent.get(type, 0) < amounts[type]:
			return false
	return true


func status(mission: Mission) -> String:
	var parts := PackedStringArray()
	for type: String in amounts:
		parts.append("%d/%d %s" % [
			clampi(mission.orbit.sent.get(type, 0), 0, amounts[type]), amounts[type],
			Economy.display_name(type).to_lower()
		])
	return "To orbit: %s" % ", ".join(parts)


func brief() -> String:
	return "Send %s to orbit with a Launch Pad." % Economy.describe(amounts)
