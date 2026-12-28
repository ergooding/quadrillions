## Settlement — a base of the natives. It is made of native buildings, and waves set out from
## some of them. MapGenerator decides where it is and what it has. NativeBuildings puts the
## buildings up at the start of a run and keeps the rest up to date.
class_name Settlement
extends RefCounted

## What made the natives settle here.
enum Reason { RESOURCES, WATER }

## How far beyond its edge its guards go, in cells.
const GUARD_RANGE: float = 9.0

const SAVED: Array[StringName] = [
	&"area", &"reason", &"worth", &"distance", &"cover", &"is_revealed", &"is_destroyed",
]


## Where a building of it stands from the start.
class Place:
	var data: NativeBuildingData = null
	## In cells from the map's corner.
	var at: Vector2 = Vector2.ZERO


## The cells it covers. Nobody can build on them while it stands.
var area: Rect2i = Rect2i()
var reason: Reason = Reason.RESOURCES
## How good the spot is, from 0 to 1. Better ones have more buildings.
var worth: float = 0.0
## Steps from the Town Hall, going around cliffs and lakes.
var distance: int = 0
var places: Array[Place] = []
## What seems to grow and lie on its cells while the player doesn't know about it, as
## cell -> place in MapData.scenery_types. Otherwise its clearing would give it away.
var cover: Dictionary = {}

## The buildings that stand, during a run.
var buildings: Array[NativeBuilding] = []
## True once the player has found it. See FirstContact.
var is_revealed: bool = true
## True once all of its buildings are gone.
var is_destroyed: bool = false

var _territory: Territory = null


func center() -> Vector2:
	return Vector2(area.position) + Vector2(area.size) * 0.5


## The same on flat ground.
func middle() -> Vector3:
	return Vector3(center().x, 0.0, center().y)


## The buildings that natives of a wave set out from.
func senders() -> Array[NativeBuilding]:
	return buildings.filter(func(building: NativeBuilding) -> bool:
		return SendAbility.of(building.data) != null)


## Spots beside a building that sends natives, to follow where a wave will go.
static func sample_positions(sender: NativeBuilding, count: int) -> Array[Vector3]:
	var result: Array[Vector3] = []
	# Across the way to the Town Hall, so that the lines start side by side.
	var home := Vector3(Terrain.map.home.x + 0.5, 0.0, Terrain.map.home.y + 0.5)
	var across := sender.position.direction_to(home).cross(Vector3.UP)
	var spread := SendAbility.of(sender.data).spread
	for i: int in range(count):
		result.append(sender.position + across * ((i + 0.5) / count - 0.5) * spread * 2.0)
	return result


## Where its guards stay.
func territory() -> Territory:
	if _territory == null:
		_territory = Territory.new()
		_territory.center = middle()
		_territory.radius = area.size.x * 0.5 + GUARD_RANGE
	return _territory


## NativeBuildings says which of its buildings stand.
func save() -> Dictionary:
	var result := SaveLinks.pick(self, SAVED)
	result["places"] = places.map(func(place: Place) -> Array:
		return [SaveLinks.path_of(place.data), place.at])
	return result


static func restored(saved: Dictionary) -> Settlement:
	var result := Settlement.new()
	SaveLinks.put(result, SAVED, saved)
	for row: Array in saved["places"]:
		var place := Place.new()
		place.data = SaveLinks.data_at(row[0]) as NativeBuildingData
		place.at = row[1]
		result.places.append(place)
	return result
