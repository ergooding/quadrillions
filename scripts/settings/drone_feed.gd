## DroneFeed — shows the game as if a drone sent it by antenna to a tube television of the
## 1980s. A readout lies over the picture of the world, and one sheet with drone_feed.gdshader
## over that, or over the whole interface too. It only changes how things look. Clicks must land
## on what the player sees, so TubeGlass knows how the picture is bent.
## For the afterimage, a small copy of the window is kept from one frame to the next.
## Made by Settings, which holds what the player chose.
class_name DroneFeed
extends CanvasLayer

## Right over the world, below everything of the interface.
const UNDER_INTERFACE: int = -1
## Over every window.
const OVER_INTERFACE: int = 100

## The longest that the tube takes to fade, in seconds, to about a third.
const LONGEST_FADE: float = 0.16
## The copy has this share of the window's width and height.
const COPY_SHARE: float = 0.5

var _copy: SubViewport = null
var _sheet: ColorRect = null
var _material: ShaderMaterial = null
var _readout: FeedReadout = null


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
	set_process(is_shown)
	_copy.render_target_update_mode = (
		SubViewport.UPDATE_ALWAYS if is_shown and Settings.amount(&"feed_afterimage") > 0.0
		else SubViewport.UPDATE_DISABLED)
