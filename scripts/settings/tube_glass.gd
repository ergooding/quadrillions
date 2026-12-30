## TubeGlass — how the thick glass of the drone feed's screen bends the picture towards its rim.
## The middle stays as it is. The shader bends what the player sees (see drone_feed.gdshader,
## which has the same formula), so whoever goes from the cursor to the world asks to_picture
## first, and whoever draws something at a spot in the world asks to_screen.
## Positions are those of the window, in interface units.
class_name TubeGlass
extends RefCounted

## From this share of the way to the rim on it bends.
const FLAT: float = 0.5
## How far the full setting moves the picture, and bows the rim, in halves of the window.
const PULL: float = 0.11
const BOW: float = 0.045
## How close to_screen gets, in halves of the window, and how many steps it takes at most.
const CLOSE: float = 0.0002
const MOST_STEPS: int = 40

## From 0 to 1. DroneFeed keeps it up to date.
static var amount: float = 0.0


## What the camera sees at a place on the screen is drawn at this place of its picture.
static func to_picture(at: Vector2) -> Vector2:
	if amount <= 0.0:
		return at
	var half := _half_window()
	return (_bend(at / half - Vector2.ONE) + Vector2.ONE) * half


## Where on the screen a place of the camera's picture shows.
static func to_screen(at: Vector2) -> Vector2:
	if amount <= 0.0:
		return at
	var half := _half_window()
	var goal := at / half - Vector2.ONE
	var far := maxf(absf(goal.x), absf(goal.y))
	# In the flat middle, or out of view.
	if far <= FLAT * 0.9 or far >= 1.0:
		return at
	var found := goal
	for i: int in range(MOST_STEPS):
		var miss := goal - _bend(found)
		found += miss * 0.6
		if absf(miss.x) + absf(miss.y) < CLOSE:
			break
	return (found + Vector2.ONE) * half


## From -1 to 1 in both directions. The same as bend in the shader.
static func _bend(off: Vector2) -> Vector2:
	var near := clampf((pow(pow(off.x, 8.0) + pow(off.y, 8.0), 0.125) - FLAT) / (1.0 - FLAT), 0.0, 1.0)
	var pull := 6.75 * near * near * (1.0 - near) * PULL * amount
	var bow := BOW * amount * near * near
	return off * (Vector2.ONE * (1.0 - pull) + bow * Vector2(off.y * off.y, off.x * off.x))


static func _half_window() -> Vector2:
	return (Engine.get_main_loop() as SceneTree).root.get_visible_rect().size * 0.5
