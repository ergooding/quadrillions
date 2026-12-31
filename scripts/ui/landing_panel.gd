## LandingPanel — what stands on the window while a run starts: the box at the top left, a line
## at the bottom for why something isn't possible, and whoever talks to the player.
## CircleScreen and LandingScreen each have one.
class_name LandingPanel
extends CanvasLayer

## The player doesn't want to play this map.
signal leave_requested

const WIDTH: float = 490.0
const EDGE: float = 20.0
## Seconds after a step has shown up in which a click doesn't count. It was meant for what was
## there before, such as the second one of a double click, or came while the game was loading.
const SETTLE_TIME: float = 0.4
## How far the view moves to the left, as a share of the distance of the camera, so that what is
## in the middle shows beside the box.
const SIDESTEP: float = 0.25

## What the box says below the hint.
var facts: String = "":
	set(value):
		facts = value
		_facts.text = value
## Why a click does nothing here, or "".
var problem: String = "":
	set(value):
		problem = value
		_problem.text = value

## Pictures and milliseconds since it can be seen.
var _pictures: int = 0
var _seen_since: int = 0

var _facts: Label = null
var _problem: Label = null


## With a note, its detail takes the place of the hint, and the speaker says its lines.
static func create(
		title: String, hint: String, height: float, note: TutorialStep, speaker: Speaker) -> LandingPanel:
	var result := LandingPanel.new()
	result._build(title, hint, height, note, speaker)
	return result


func _process(_delta: float) -> void:
	_pictures += 1
	# The first ones take as long as the loading did.
	if _pictures <= 3:
		_seen_since = Time.get_ticks_msec()


## True once a click is meant for this step.
func takes_clicks() -> bool:
	return _pictures > 3 and Time.get_ticks_msec() - _seen_since >= SETTLE_TIME * 1000.0


## Look at a spot from a distance, with room for the box.
static func look_at(camera_rig: CameraRig, spot: Vector3, distance: float, at_once: bool = false) -> void:
	camera_rig.zoom_to(distance, at_once)
	camera_rig.go_to(
		spot + Vector3.LEFT.rotated(Vector3.UP, camera_rig.rotation.y) * distance * SIDESTEP)


func _build(title: String, hint: String, height: float, note: TutorialStep, speaker: Speaker) -> void:
	var panel := FramedPanel.new()
	panel.position = Vector2(14.0, 14.0)
	panel.size = Vector2(WIDTH, height)
	panel.screens = [Rect2(10.0, 10.0, -10.0, -10.0)]
	add_child(panel)
	var rows := VBoxContainer.new()
	rows.position = Vector2(EDGE, 18.0)
	rows.size.x = WIDTH - EDGE * 2.0
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(rows)
	_add_label(rows, title, UiArt.INK)
	_add_label(rows, note.detail if note != null else hint, UiArt.TEXT_DIM)
	_facts = _add_label(rows, "", UiArt.TEXT)
	var button := ConsoleButton.new()
	button.text = "Back to the sector" if GameRun.setup.is_expedition else "Main menu"
	button.position = Vector2(18.0, height - 46.0)
	button.size = Vector2(WIDTH - 36.0, 28.0)
	button.pressed.connect(func() -> void: leave_requested.emit())
	panel.add_child(button)

	if note != null:
		var comms := CommsPanel.new()
		add_child(comms)
		comms.position = Vector2(WIDTH + 28.0, 14.0)
		comms.say(speaker, note.lines)

	_problem = UiArt.label("", UiArt.RED)
	_problem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_problem.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_problem.offset_top = -60.0
	_problem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_problem)


func _add_label(rows: Container, text: String, color: Color) -> Label:
	var label := UiArt.label(text, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(label)
	return label
