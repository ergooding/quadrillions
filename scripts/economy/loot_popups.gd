## LootPopups — small icons that float up from a kill to show what it yielded.
class_name LootPopups
extends Node3D

const LIFETIME: float = 1.0
const RISE: float = 1.4
const SPACING: float = 0.9
## No new ones appear while this many are showing, to keep big fights readable.
const MAX_SHOWN: int = 60


## Show the kinds of resources in a kill's loot above a spot on the ground.
func show_loot(ground_pos: Vector3, loot: Dictionary) -> void:
	if get_child_count() + loot.size() > MAX_SHOWN:
		return
	var popup := Node3D.new()
	popup.position = Terrain.lift(ground_pos) + Vector3(0.0, 1.2, 0.0)
	add_child(popup)
	var tween := popup.create_tween().set_parallel()
	tween.tween_property(popup, "position:y", popup.position.y + RISE, LIFETIME)
	var types := loot.keys()
	for i: int in range(types.size()):
		var icon := Sprite3D.new()
		icon.texture = UiArt.icon(types[i])
		icon.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		icon.pixel_size = 0.019
		icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		icon.no_depth_test = true
		# Side by side on screen, whichever way the camera faces.
		icon.offset.x = (i - (types.size() - 1) * 0.5) * SPACING / icon.pixel_size
		popup.add_child(icon)
		tween.tween_property(icon, "modulate:a", 0.0, LIFETIME * 0.4).set_delay(LIFETIME * 0.6)
	tween.chain().tween_callback(popup.queue_free)
