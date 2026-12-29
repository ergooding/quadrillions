## NewCampaignWindow — begins a campaign: whether its first world is a tutorial, and if there is
## a campaign to lose, whether the player means it. Used by the main menu and the sector.
class_name NewCampaignWindow
extends ConfirmWindow

var _check: ConsoleCheck = null


## Ask over a screen. begun is called once the new campaign has taken the place of the old one.
static func open(screen: Node, begun: Callable) -> NewCampaignWindow:
	var saved := Campaign.load_saved()
	var loss := ""
	if saved != null and saved.has_progress():
		loss = saved.summary()
	elif saved == null and Campaign.has_saved():
		loss = "There is a saved campaign, but it can't be read."
	var window := NewCampaignWindow.new()
	window._title = "Start a new campaign?" if loss != "" else "New campaign"
	window._text = (
		loss + " A new campaign replaces it for good." if loss != ""
		else "Take a sector, one world after another, until The Cradle falls.")
	window._yes = "Replace it" if loss != "" else "Begin"
	window._no = "Keep it" if loss != "" else "Not now"
	window._action = func() -> void:
		Campaign.begin_new(window._check.is_ticked)
		begun.call()
	screen.add_child(window)
	return window


func _ready() -> void:
	window_size.y = 334.0
	super()
	_check = ConsoleCheck.new()
	_check.text = "New to %s?" % ProjectSettings.get_setting("application/config/name")
	_check.position = Vector2(EDGE + 14.0, 168.0)
	_check.size = Vector2(window_size.x - (EDGE + 14.0) * 2.0, 32.0)
	# Whoever never had a campaign is most likely new.
	_check.is_ticked = not Campaign.has_saved()
	plate.add_child(_check)
	var hint := UiArt.label(
		"The first world is a small one, where the quartermaster explains the game.",
		UiArt.TEXT_DIM)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.position = Vector2(EDGE + 14.0 + ConsoleCheck.BOX + 12.0, 202.0)
	hint.size.x = window_size.x - EDGE - 14.0 - hint.position.x
	plate.add_child(hint)
