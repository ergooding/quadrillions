## KillCount — how many natives one unit or building has killed. Whoever attacks passes its own
## along with the attack, and HordeManager.damage_unit adds to it. So it also counts for a shell
## that lands later, or a whole squad together.
class_name KillCount
extends RefCounted

const META: StringName = &"kill_count"

var kills: int = 0


## That of a building, which keeps it through upgrades and improvements.
static func of_building(building: Node3D) -> KillCount:
	if not building.has_meta(META):
		building.set_meta(META, KillCount.new())
	return building.get_meta(META)
