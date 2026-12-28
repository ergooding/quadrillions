## DigInPlan — where each unit of an army goes when it digs in at a spot. DigInPlanner makes
## it, StandMarkers and RoutePreview show it, and UnitManager carries it out.
class_name DigInPlan
extends RefCounted

## What the units that dug in together share. Two of them are the same army if it is the same.
class Camp:
	var center: Vector3 = Vector3.ZERO


var camp: Camp = Camp.new()
## The cells that each unit closes, as PlayerUnit -> Array[Vector2i]. Those inside the ring
## that can't close any aren't in it.
var stands: Dictionary = {}
## Where each unit goes, as PlayerUnit -> Vector3.
var posts: Dictionary = {}


## What one unit has to know of it for a saved game.
func save_for(unit: PlayerUnit, links: SaveLinks) -> Dictionary:
	return {
		"camp": links.place_of_shared(camp), "post": posts[unit], "stand": stands.get(unit, []),
	}


static func restored_for(unit: PlayerUnit, saved: Dictionary, links: SaveLinks) -> DigInPlan:
	var result := DigInPlan.new()
	result.camp = links.shared_at(saved["camp"]) as Camp
	result.posts[unit] = saved["post"]
	if not saved["stand"].is_empty():
		var cells: Array[Vector2i] = []
		cells.assign(saved["stand"])
		result.stands[unit] = cells
	return result
