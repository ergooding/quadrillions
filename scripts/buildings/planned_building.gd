## PlannedBuilding — one building the player is about to place, and whether it
## can be. BuildingPlacer makes these; the previews show them.
class_name PlannedBuilding
extends RefCounted

enum Status {
	OK,
	## The same kind of building already stands there. Lines and circles of walls go over it.
	ALREADY_BUILT,
	## Something is in the way, or the building would do nothing there.
	BLOCKED,
	## The buildings before it in the shape use up what is in store.
	TOO_EXPENSIVE,
}

var data: BuildingData = null
var cell: Vector2i = Vector2i.ZERO
var status: Status = Status.OK


func _init(p_data: BuildingData, p_cell: Vector2i, p_status: Status) -> void:
	data = p_data
	cell = p_cell
	status = p_status


## The middle of the footprint, on the ground.
func center() -> Vector3:
	return BuildGrid.cell_to_world_center(cell, data.footprint)


## The cells it takes up.
func footprint() -> Rect2i:
	return Rect2i(cell, data.footprint)


func same_as(other: PlannedBuilding) -> bool:
	return data == other.data and cell == other.cell and status == other.status
