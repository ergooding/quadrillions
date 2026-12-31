## DroneFeed — shows the game as if a drone sent it by antenna to a tube television of the
## 1980s. A readout lies over the picture of the world, and one sheet with drone_feed.gdshader
## over that, or over the whole interface too. It only changes how things look. Clicks must land
## on what the player sees, so TubeGlass knows how the picture is bent.
## Explosions near the camera upset the reception for a moment, see blast.
## For the afterimage, a small copy of the window is kept from one frame to the next.
## Made by Settings, which holds what the player chose.
class_name DroneFeed
extends CanvasLayer

## Right over the world, below everything of the interface.
const UNDER_INTERFACE: int = -1
## Below that, for pictures that aren't the world, see make_picture_layer.
const PICTURE: int = -3
## Over every window.
const OVER_INTERFACE: int = 100

## The longest that the tube takes to fade, in seconds, to about a third.
const LONGEST_FADE: float = 0.16
## The copy has this share of the window's width and height.
const COPY_SHARE: float = 0.5

## What an explosion does to the reception depends on how far it throws things, see Push.radius:
## up to the first nothing, and from the second on everything.
const SMALL_BLAST: float = 1.0
const BIG_BLAST: float = 6.0
## This far from the camera it does half as much as right beside it.
const HALF_BLAST: float = 25.0
## How long the strongest upsets it, in seconds.
const JAM_TIME: float = 1.3
## The reception gets used to explosions, so that the player still sees something in a barrage:
## after a while of them they only do this share, and in this time without any it is as before.
const USED_TO_IT: float = 0.25
const RECOVERY: float = 5.0
## What the player sees while they set it, because time stands still then.
const EXAMPLE: float = 0.8

var _copy: SubViewport = null
var _sheet: ColorRect = null
var _material: ShaderMaterial = null
var _readout: FeedReadout = null
## How much the reception is upset, and how used it is to that, from 0 to 1.
var _jam: float = 0.0
var _used: float = 0.0
## The setting for it when it was last looked at. Below 0 is never.
var _blasts: float = -1.0


func _ready() -> void:
	name = "DroneFeed"
	# A layer of its own, so it stays with the picture when the sheet goes over the interface.
	var below := CanvasLayer.new()
	below.layer = UNDER_INTERFACE - 1
	add_child(below)
	_readout = FeedReadout.new()
	below.add_child(_readout)

	_material = ShaderMaterial.new()
	_material.shader = preload("res://scripts/settings/drone_feed.gdshader")
	_make_copy()
	_material.set_shader_parameter("last_frame", _copy.get_texture())
	_sheet = ColorRect.new()
	_sheet.material = _material
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_sheet)
	Settings.changed.connect(_refresh)
	_refresh()


## A layer for something that the feed shows in place of the world, such as the map of the sector.
## Everything on it looks like the feed, and the rest of the screen stays sharp. Whatever is
## clicked on it needs TubeGlass.to_picture, like the world.
static func make_picture_layer() -> CanvasLayer:
	var result := CanvasLayer.new()
	result.layer = PICTURE
	return result


## Viewports in the tree are drawn before the window, so this holds the frame before, effect
## and all. So each trail contains the ones before it and fades out by itself.
func _make_copy() -> void:
	_copy = SubViewport.new()
	_copy.disable_3d = true
	_copy.gui_disable_input = true
	var picture := TextureRect.new()
	picture.texture = get_tree().root.get_texture()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_copy.add_child(picture)
	add_child(_copy)
	get_tree().root.size_changed.connect(_fit_copy)
	_fit_copy()


func _fit_copy() -> void:
	_copy.size = Vector2i(Vector2(get_tree().root.size) * COPY_SHARE).maxi(2)


func _process(delta: float) -> void:
	# The same trail at any frame rate.
	var fade := LONGEST_FADE * Settings.amount(&"feed_afterimage")
	_material.set_shader_parameter("kept", exp(-delta / fade) if fade > 0.0 else 0.0)
	# Weaker ones count for more than their share, or only the strongest would show.
	_material.set_shader_parameter("jam", pow(_jam * _blasts, 0.8) * smoothstep(
		0.0, 0.12, Settings.amount(&"feed_strength")))
	_jam = maxf(_jam - delta / JAM_TIME, 0.0)
	_used = maxf(_used - delta / RECOVERY, 0.0)


## An explosion went off that throws things so far. The closer to the camera and the bigger, the
## more it upsets the reception. Many at once do no more than the strongest of them.
func blast(at: Vector3, radius: float, camera: Camera3D) -> void:
	var away := camera.global_position.distance_to(at) / HALF_BLAST
	var force := smoothstep(SMALL_BLAST, BIG_BLAST, radius) / (1.0 + away * away)
	force *= lerpf(1.0, USED_TO_IT, _used)
	_used = minf(_used + force * 0.35, 1.0)
	if force <= _jam:
		return
	_jam = force
	var height := camera.get_viewport().get_visible_rect().size.y
	_material.set_shader_parameter("jam_at", 1.0 if camera.is_position_behind(at)
		else clampf(camera.unproject_position(at).y / height, 0.0, 1.0))


func _refresh() -> void:
	var strength := Settings.amount(&"feed_strength")
	var is_shown := Settings.is_on(&"feed_on") and strength > 0.0
	# Hidden, it costs nothing.
	_sheet.visible = is_shown
	_readout.is_wanted = is_shown and Settings.is_on(&"feed_readout")
	# Readable at a low strength already, like in the shader.
	_readout.modulate.a = smoothstep(0.0, 0.12, strength)
	layer = OVER_INTERFACE if Settings.is_on(&"feed_over_interface") else UNDER_INTERFACE
	_material.set_shader_parameter("strength", strength)
	for part: String in ["interference", "glow", "softness", "glass"]:
		_material.set_shader_parameter(part, Settings.amount("feed_" + part))
	# Buttons can't be bent along, so over the interface the picture stays straight.
	TubeGlass.amount = (
		Settings.amount(&"feed_glass") * smoothstep(0.0, 0.12, strength)
		if is_shown and layer == UNDER_INTERFACE else 0.0)
	_material.set_shader_parameter("bending", TubeGlass.amount)
	var blasts := Settings.amount(&"feed_blasts")
	if _blasts >= 0.0 and blasts != _blasts:
		_jam = EXAMPLE
		_material.set_shader_parameter("jam_at", 0.5)
	_blasts = blasts
	set_process(is_shown)
	_copy.render_target_update_mode = (
		SubViewport.UPDATE_ALWAYS if is_shown and Settings.amount(&"feed_afterimage") > 0.0
		else SubViewport.UPDATE_DISABLED)
