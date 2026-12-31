## FeedReadout — what the camera of the drone writes into its picture: whether it records, how
## long, which way it looks and how high it is. Only during a run. See DroneFeed.
class_name FeedReadout
extends Control

const COLOR := Color(0.92, 0.96, 0.90, 0.85)
const LAMP := Color(1.0, 0.16, 0.10)
## The frame of the viewfinder stays clear of the panels at the sides and of the console.
const TOP: float = HUD.TOP_HEIGHT + 18.0
const SIDE: float = 322.0
const BOTTOM: float = 212.0
const LINE: float = 24.0
const CORNER: float = 26.0
const FRAMES: float = 30.0

## Set by DroneFeed.
var is_wanted: bool = false

## How long time went on in this run.
var _time: float = 0.0
var _scene: Node = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = UiArt.FILTER
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	var scene := get_tree().current_scene
	if scene != _scene:
		_scene = scene
		_time = 0.0
	if not get_tree().paused:
		_time += delta
	visible = is_wanted and get_viewport().get_camera_3d() != null
	if visible:
		queue_redraw()


func _draw() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var is_paused := get_tree().paused
	# The glass bends it, but must not push it below the bar at the top.
	var at := TubeGlass.to_picture(Vector2(SIDE + 12.0, TOP + 28.0))
	if is_paused:
		draw_rect(Rect2(at + Vector2(0.0, -14.0), Vector2(5.0, 14.0)), COLOR)
		draw_rect(Rect2(at + Vector2(9.0, -14.0), Vector2(5.0, 14.0)), COLOR)
	elif fmod(_time, 1.6) < 1.0:
		draw_rect(Rect2(at + Vector2(0.0, -13.0), Vector2(12.0, 12.0)), LAMP)
	_write("PAUSE" if is_paused else "REC", at + Vector2(22.0, 0.0))
	var seconds := int(_time)
	_write("%02d:%02d:%02d:%02d" % [
		seconds / 3600, seconds / 60 % 60, seconds % 60, int(fmod(_time, 1.0) * FRAMES)
	], at + Vector2(0.0, LINE))
	# North is up on the minimap.
	var ahead := -camera.global_basis.z
	var heading := roundi(rad_to_deg(atan2(ahead.x, -ahead.z)))
	_write("HDG %03d" % posmod(heading, 360), at + Vector2(0.0, LINE * 2.0))
	var height := camera.global_position.y - Terrain.height_at(camera.global_position)
	_write("ALT %03d" % maxi(roundi(height), 0), at + Vector2(0.0, LINE * 3.0))
	_draw_corners(Rect2(SIDE, TOP, size.x - SIDE * 2.0, size.y - TOP - BOTTOM))


func _write(text: String, at: Vector2) -> void:
	UiArt.draw_text(self, text, at, COLOR)


## The frame of a viewfinder.
func _draw_corners(frame: Rect2) -> void:
	for x: float in [0.0, 1.0]:
		for y: float in [0.0, 1.0]:
			var corner := TubeGlass.to_picture(frame.position + frame.size * Vector2(x, y))
			var inward := Vector2(1.0 - x * 2.0, 1.0 - y * 2.0)
			for side: Vector2 in [Vector2(CORNER, 2.0), Vector2(2.0, CORNER)]:
				draw_rect(Rect2(corner, side * inward).abs(), Color(COLOR, 0.55))
