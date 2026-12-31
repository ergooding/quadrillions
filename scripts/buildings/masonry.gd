## Masonry — how much health a building has where it stands: what its type has, and what its
## neighbors make of it. BuildGrid asks it for the buildings that stand, and FlowLayout for planned
## ones too, so that natives break through where the preview says.
class_name Masonry
extends RefCounted


## False as long as no neighbor matters, which saves looking for them.
static func matters_for(data: BuildingData) -> bool:
	return (
		JoinAbility.of(data) != null
		or Progress.creed.walled_tower_health > 0.0 and data.is_tower()
		or Progress.creed.towered_wall_health > 0.0 and data.is_wall())


## type_at gives the BuildingData on a cell, or null.
static func full_health(data: BuildingData, area: Rect2i, type_at: Callable) -> float:
	var result := data.full_health()
	if not matters_for(data):
		return result
	if JoinAbility.of(data) != null:
		var wall := joined_wall(area, type_at)
		if wall != null:
			result = maxf(result, wall.full_health())
	elif data.is_wall():
		if _touches(area, type_at, func(other: BuildingData) -> bool: return other.is_tower()) != null:
			result *= 1.0 + Progress.creed.towered_wall_health
	elif _touches(area, type_at, func(other: BuildingData) -> bool: return other.is_wall()) != null:
		result *= 1.0 + Progress.creed.walled_tower_health
	return result


## The type of wall that what stands on an area touches, by itself or by a tower, or null.
static func joined_wall(area: Rect2i, type_at: Callable) -> BuildingData:
	var is_wall := func(other: BuildingData) -> bool: return other.is_wall()
	var wall := _touches(area, type_at, is_wall)
	if wall != null:
		return wall
	for cell: Vector2i in cells_around(area):
		var tower: BuildingData = type_at.call(cell)
		if tower != null and tower.is_tower():
			wall = _touches(Rect2i(cell, Vector2i.ONE), type_at, is_wall)
			if wall != null:
				return wall
	return null


## The first type beside an area that fits, or null.
static func _touches(area: Rect2i, type_at: Callable, fits: Callable) -> BuildingData:
	for cell: Vector2i in cells_around(area):
		var other: BuildingData = type_at.call(cell)
		if other != null and fits.call(other):
			return other
	return null


## All cells that touch an area, at a corner too.
static func cells_around(area: Rect2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for x: int in range(area.position.x - 1, area.end.x + 1):
		for y: int in range(area.position.y - 1, area.end.y + 1):
			if not area.has_point(Vector2i(x, y)):
				result.append(Vector2i(x, y))
	return result
