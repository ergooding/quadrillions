## KillCount — how many natives one unit or building has killed. Whoever attacks passes its own
## along with the attack, and HordeManager.damage_unit adds to it. So it also counts for a shell
## that lands later, or a whole squad together.
class_name KillCount
extends RefCounted

const META: StringName = &"kill_count"

var kills: int = 0
## How many buildings of the locals it has brought down.
var wrecked: int = 0
## True for one that BuildingData.is_tower.
var is_tower: bool = false
## The type of whoever it is, for FightRecorder.
var by: StringName = &""


func _init(p_by: StringName = &"") -> void:
	by = p_by


## That of a building, which keeps it through upgrades and improvements.
static func of_building(building: Node3D) -> KillCount:
	if not building.has_meta(META):
		building.set_meta(META, KillCount.new())
	var result: KillCount = building.get_meta(META)
	var data: BuildingData = building.get_meta("building_data")
	result.by = data.id   # after an upgrade too
	result.is_tower = data.is_tower()
	return result
