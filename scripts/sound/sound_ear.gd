## SoundEar — where the player listens from. That is the drone, which looks at a spot from a
## distance, and if something is selected, also a microphone at that. BattleSound owns it, and
## all that plays asks it how loud something is and on which side.
class_name SoundEar
extends RefCounted

## What is quieter than this, in decibels, isn't worth playing.
const SILENT: float = -45.0

var recipe: SoundRecipe = null
var camera_rig: CameraRig = null

## How far away the drone is, from 0 (close) to 1 (as far as it matters).
var zoom: float = 0.0
## The selected thing that is listened to directly, or null, and where it is.
var subject: Variant = null
var subject_at: Vector3 = Vector3.ZERO
## How much of the direct feed there is, from 0 to 1, while it changes over.
var feed: float = 0.0

var _spot: Vector3 = Vector3.ZERO
var _right: Vector3 = Vector3.RIGHT
## Half the width of what is in view at that spot, in cells.
var _half_view: float = 20.0


func look() -> void:
	var camera := camera_rig.get_camera()
	_spot = Vector3(camera_rig.position.x, 0.0, camera_rig.position.z)
	_right = Vector3.RIGHT.rotated(Vector3.UP, camera_rig.rotation.y)
	var distance := camera.global_position.distance_to(camera_rig.position)
	zoom = clampf(
		inverse_lerp(log(recipe.near), log(recipe.far), log(maxf(distance, 0.1))), 0.0, 1.0)
	var view := camera.get_viewport().get_visible_rect().size
	_half_view = maxf(distance * tan(deg_to_rad(camera.fov) * 0.5) * view.x / view.y, 8.0)


## True if the direct feed takes in what happens at a spot. The drone then doesn't.
func is_in_feed(at: Vector3) -> bool:
	return subject != null and _flat(at - subject_at).length() <= recipe.feed_far


## The bus for a spot in the direct feed: the further away, the duller it is and the more it echoes.
func place(at: Vector3) -> StringName:
	var away := _flat(at - subject_at).length()
	return (
		SoundMixer.DIRECT if away <= recipe.feed_near
		else SoundMixer.MIDDLE if away <= recipe.feed_reach else SoundMixer.AFAR)


## Decibels that are lost on the way from a spot, 0 or less. Whoever is selected too is never far
## away in the direct feed.
func loss(at: Vector3, in_feed: bool, is_own: bool = false) -> float:
	if in_feed:
		var near := _flat(at - subject_at).length() / 5.0
		var result := -linear_to_db(1.0 + pow(near, recipe.feed_falloff) * 0.6)
		return maxf(result, -recipe.feed_own_less) if is_own else result
	var away := _flat(at - _spot).length() / _half_view
	return -linear_to_db(1.0 + away * away * 1.2) - recipe.far_less * zoom


## From -1 (left) to 1 (right), as seen from the camera, also in the direct feed.
func side(at: Vector3, in_feed: bool) -> float:
	if in_feed:
		return clampf(_flat(at - subject_at).dot(_right) / 5.0, -1.0, 1.0)
	return clampf(_flat(at - _spot).dot(_right) / _half_view, -1.0, 1.0)


## True if a spot is about in the middle of what the camera shows.
func is_in_view(at: Vector3) -> bool:
	return _flat(at - _spot).length() < _half_view * 0.6


## How much something must matter to get through to the drone.
func needed() -> float:
	return recipe.needed_far * zoom * Settings.amount(&"sound_microphone")


static func _flat(way: Vector3) -> Vector3:
	return Vector3(way.x, 0.0, way.z)
