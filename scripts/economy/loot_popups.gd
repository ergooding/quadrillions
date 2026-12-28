## LootPopups — see-through counters over the map that add up what the player gains there,
## such as "+240" next to the icon for money. What drops close to a counter that still shows
## is added to it, so a long fight shows one growing number instead of an icon for each kill.
class_name LootPopups
extends CanvasLayer

## What is gained this many cells from a counter, or closer, is added to it.
const REACH: float = 10.0
## The same on screen, in interface units, so that counters don't cover each other from afar.
const REACH_ON_SCREEN: float = 130.0
## Seconds that a counter stays after the last thing was added, and then takes to fade.
const STAY: float = 1.6
const FADE: float = 0.8
const OPACITY: float = 0.6
## How high above the ground it shows, in cells.
const HEIGHT: float = 2.2

const LETTERS: float = 2.0
const LINE_HEIGHT: float = 22.0
const GAP: float = 5.0


## What was gained around one spot. A group, so that it fades as one picture: otherwise the
## dark edges of the letters would shine through them.
class Counter:
	extends CanvasGroup

	var spot: Vector3
	var gained: Dictionary = {}   # resource id -> amount
	var idle: float = 0.0         # seconds since something was added
	var _lines := Node2D.new()

	func _init() -> void:
		texture_filter = UiArt.FILTER
		_lines.draw.connect(_draw_lines)
		add_child(_lines)

	func add(loot: Dictionary) -> void:
		gained = Economy.sum(gained, loot)
		idle = 0.0
		_lines.queue_redraw()

	func _draw_lines() -> void:
		var icon_size := Vector2(UiArt.ICON_SIZE)
		var types := gained.keys()
		for i: int in range(types.size()):
			var text := "+%d" % gained[types[i]]
			var left := -roundf((UiArt.text_width(text, LETTERS) + GAP + icon_size.x) * 0.5)
			var middle := (i - types.size() + 0.5) * LINE_HEIGHT
			var end := left + UiArt.draw_text(
				_lines, text, Vector2(left, roundf(middle + UiArt.cap_height(LETTERS) * 0.5)),
				UiArt.TEXT, LETTERS)
			_lines.draw_texture_rect(UiArt.icon(types[i]), Rect2(
				Vector2(end + GAP, roundf(middle - icon_size.y * 0.5)), icon_size), false)


func _init() -> void:
	layer = 0   # over the map, and under the interface


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	for counter: Counter in get_children():
		if not get_tree().paused:
			counter.idle += delta
		if counter.idle >= STAY + FADE:
			remove_child(counter)
			counter.queue_free()
			continue
		counter.self_modulate.a = OPACITY * clampf((STAY + FADE - counter.idle) / FADE, 0.0, 1.0)
		counter.visible = camera != null and not camera.is_position_behind(counter.spot)
		if counter.visible:
			counter.position = camera.unproject_position(counter.spot).round()


## Add what was gained at a spot on the ground.
func show_loot(ground_pos: Vector3, loot: Dictionary) -> void:
	if loot.is_empty():
		return
	var spot := Terrain.lift(ground_pos) + Vector3.UP * HEIGHT
	var counter := _counter_for(spot)
	if counter == null:
		counter = Counter.new()
		counter.spot = spot
		counter.visible = false   # until it is put in its place
		add_child(counter)
	counter.add(loot)


## The closest counter that this belongs to, or null if it needs one of its own.
func _counter_for(spot: Vector3) -> Counter:
	var closest: Counter = null
	var least := INF
	for counter: Counter in get_children():
		var away := spot.distance_to(counter.spot)
		if away < least and (away <= REACH or _are_close_on_screen(spot, counter.spot)):
			closest = counter
			least = away
	return closest


func _are_close_on_screen(first: Vector3, second: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.is_position_behind(first) or camera.is_position_behind(second):
		return false
	return camera.unproject_position(first).distance_to(camera.unproject_position(second)) <= REACH_ON_SCREEN
