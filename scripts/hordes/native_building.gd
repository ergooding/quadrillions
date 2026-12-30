## NativeBuilding — one building of a native settlement during play. NativeBuildings owns them all.
## It is an enemy that never moves, so that towers, units, fire and explosions hurt it like any
## other. It closes no cells: natives and units walk between and through them.
class_name NativeBuilding
extends HordeUnit

## Natives come out at least this far inside the edge of their settlement. More than
## FlowField.MARGIN, so that they don't start against a cliff.
const EDGE: float = 0.3

var settlement: Settlement = null
## Seconds until it lets out guards again.
var guard_left: float = 0.0
## Its number among all that stood at the start.
var number: int = 0


func _init(p_data: NativeBuildingData, at: Vector2, p_settlement: Settlement) -> void:
	data = p_data
	settlement = p_settlement
	position = Vector3(at.x, 0.0, at.y)
	hp = data.max_health
	# Vary each one, but the same way every time.
	var turn := fmod(at.x * 7.0 + at.y * 13.0, TAU)
	facing = Vector3(cos(turn), 0.0, sin(turn))
	lane = fmod(at.x * 3.0 + at.y, 1.0)
	size = 0.94 + lane * 0.12
	var attack := AttackAbility.of(data)
	if attack != null:
		weapon = Weapon.new(attack)


## Its edge, because nobody can get to its middle.
func spot_towards(from: Vector3) -> Vector3:
	var offset := from - position
	offset.y = 0.0
	return position + offset.limit_length(data.radius)


func is_building() -> bool:
	return true


## A spot beside it where natives come out. part goes from 0 to 1 around it. It is always on the
## cleared ground of the settlement: a cliff, water or trees may begin right behind that, and
## nobody gets out of those.
func way_out(part: float) -> Vector3:
	var send := SendAbility.of(data)
	var out := position + Vector3.RIGHT.rotated(Vector3.UP, part * TAU) * send.spread
	var from := Vector2(settlement.area.position) + Vector2.ONE * EDGE
	var to := Vector2(settlement.area.end) - Vector2.ONE * EDGE
	return Vector3(clampf(out.x, from.x, to.x), 0.0, clampf(out.z, from.y, to.y))


func save(links: SaveLinks) -> Dictionary:
	var result := super(links)
	result["guard_left"] = guard_left
	return result


func restore(saved: Dictionary, links: SaveLinks) -> void:
	super(saved, links)
	guard_left = saved["guard_left"]
