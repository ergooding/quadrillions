## NewCampaignWindow — begins a campaign: how many locals it has, whether its first world is a
## tutorial, and if there is
## a campaign to lose, whether the player means it. Used by the main menu and the sector.
class_name NewCampaignWindow
extends ConfirmWindow

const ROW: float = 168.0
const KEY_HEIGHT: float = 34.0

var _check: ConsoleCheck = null
var _difficulty: Difficulty = null
var _keys: Dictionary = {}   # Difficulty -> ConsoleButton
var _about: Label = null


## Ask over a screen. begun is called once the new campaign has taken the place of the old one.
static func open(screen: Node, begun: Callable) -> NewCampaignWindow:
	var saved := Campaign.load_saved()
	var loss := ""
	if saved != null and saved.has_progress():
		loss = saved.summary()
	elif saved == null and Campaign.has_saved():
		loss = "There is a saved campaign, but it can't be read."
	var window := NewCampaignWindow.new()
	# Whoever starts over most likely wants the same again.
	window._difficulty = saved.difficulty if saved != null else _recipe().default_difficulty
	window._title = "Start a new campaign?" if loss != "" else "New campaign"
	window._text = (
		loss + " A new campaign replaces it for good." if loss != ""
		else "Take a sector, one world after another, until The Cradle falls.")
	window._yes = "Replace it" if loss != "" else "Begin"
	window._no = "Keep it" if loss != "" else "Not now"
	window._action = func() -> void:
		Campaign.begin_new(window._check.is_ticked, window._difficulty)
		begun.call()
	screen.add_child(window)
	return window


func _ready() -> void:
	window_size.y = 424.0
	super()
	_add_difficulties()
	_check = ConsoleCheck.new()
	_check.text = "New to %s?" % ProjectSettings.get_setting("application/config/name")
	_check.position = Vector2(EDGE + 14.0, 258.0)
	_check.size = Vector2(window_size.x - (EDGE + 14.0) * 2.0, 32.0)
	# Whoever never had a campaign is most likely new.
	_check.is_ticked = not Campaign.has_saved()
	plate.add_child(_check)
	var hint := UiArt.label(
		"The first world is a small one, where the quartermaster explains the game.",
		UiArt.TEXT_DIM)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.position = Vector2(EDGE + 14.0 + ConsoleCheck.BOX + 12.0, 292.0)
	hint.size.x = window_size.x - EDGE - 14.0 - hint.position.x
	plate.add_child(hint)


## A key for each, of which one is always picked, and what that one means.
func _add_difficulties() -> void:
	var all := _recipe().difficulties
	var room := window_size.x - (EDGE + 14.0) * 2.0
	var width := (room - EDGE * (all.size() - 1)) / all.size()
	for i: int in range(all.size()):
		var key := add_button(
			all[i].display_name, EDGE + 14.0 + i * (width + EDGE), _pick.bind(all[i]))
		key.position.y = ROW
		key.size = Vector2(width, KEY_HEIGHT)
		_keys[all[i]] = key
	_about = UiArt.label("", UiArt.TEXT_DIM)
	_about.position = Vector2(EDGE + 14.0, ROW + KEY_HEIGHT + 10.0)
	plate.add_child(_about)
	_pick(_difficulty)


func _pick(difficulty: Difficulty) -> void:
	_difficulty = difficulty
	_about.text = difficulty.description
	for other: Difficulty in _keys:
		_keys[other].active = other == difficulty


static func _recipe() -> CampaignRecipe:
	return load(Campaign.RECIPE) as CampaignRecipe
