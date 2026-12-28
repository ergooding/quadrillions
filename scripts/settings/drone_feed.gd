## DroneFeed — shows the game as if a drone sent it by antenna to a tube television of the
## 1980s. A readout lies over the picture of the world, and one sheet with drone_feed.gdshader
## over that, or over the whole interface too. It only changes how things look: nothing is
## bent or moved for long, because clicks must land on what the player sees.
## Made by Settings, which holds what the player chose.
class_name DroneFeed
extends CanvasLayer

## Right over the world, below everything of the interface.
const UNDER_INTERFACE: int = -1
## Over every window.
const OVER_INTERFACE: int = 100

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
	_sheet = ColorRect.new()
	_sheet.material = _material
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_sheet)
	Settings.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	var strength := Settings.amount(&"feed_strength")
	var is_shown := Settings.is_on(&"feed_on") and strength > 0.0
	# Hidden, it costs nothing.
	_sheet.visible = is_shown
	_readout.is_wanted = is_shown and Settings.is_on(&"feed_readout")
	_readout.modulate.a = clampf(strength * 1.5, 0.0, 1.0)
	layer = OVER_INTERFACE if Settings.is_on(&"feed_over_interface") else UNDER_INTERFACE
	_material.set_shader_parameter("strength", strength)
	_material.set_shader_parameter("interference", Settings.amount(&"feed_interference"))
