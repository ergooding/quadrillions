## MapLabel — interface text pinned to a spot in the world.
class_name MapLabel
extends Label

var camera: Camera3D = null
var world_position: Vector3 = Vector3.ZERO
## Set to "" to hide the label.
var shown_text: String = ""
## Stop at the edge of the open part of the window instead of leaving it.
var keep_on_screen: bool = false


static func create(p_camera: Camera3D, color: Color) -> MapLabel:
	var result := MapLabel.new()
	UiArt.style_label(result, color)
	result.camera = p_camera
	result.visible = false
	return result


func show_at(at: Vector3, what: String) -> void:
	world_position = at
	shown_text = what
	_follow()


func _process(_delta: float) -> void:
	_follow()


func _follow() -> void:
	visible = shown_text != "" and not camera.is_position_behind(world_position)
	if not visible:
		return
	if text != shown_text:
		text = shown_text
	size = get_minimum_size()
	var at := TubeGlass.to_screen(camera.unproject_position(world_position)) - size * 0.5
	if keep_on_screen:
		var window := get_viewport_rect().size
		at.x = clampf(at.x, 8.0, window.x - size.x - 8.0)
		at.y = clampf(at.y, HUD.covered_top() + 8.0, window.y - HUD.covered_bottom() - size.y - 8.0)
	position = at.round()
