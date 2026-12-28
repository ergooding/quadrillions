## SavesWindow — the saved games: load or delete one, and during a run also save it, under a new
## name or over an older game. main.gd opens it with what saves the run, and MainMenu without.
class_name SavesWindow
extends ModalWindow

const WINDOW_SIZE := Vector2(720.0, 600.0)
const ROW_HEIGHT: float = 62.0
const KIND_NAMES: Dictionary = {
	SavedGames.Kind.QUICK: "Quicksave", SavedGames.Kind.AUTO: "Autosave",
	SavedGames.Kind.LEFT: "Left behind",
}

static var _open: SavesWindow = null

## Takes a name, a kind and maybe the path of a game to replace, and returns what went wrong.
## Not valid outside of a run.
var saver: Callable
## What loading costs the player of the run that is going on, or "".
var loss: String = ""

var _name: LineEdit = null
var _list: VBoxContainer = null
var _foot: Label = null


static func open(tree: SceneTree, p_saver: Callable = Callable(), p_loss: String = "") -> void:
	if is_open():
		return
	_open = SavesWindow.new()
	_open.saver = p_saver
	_open.loss = p_loss
	tree.root.add_child(_open)


static func is_open() -> bool:
	return is_instance_valid(_open) and not _open.is_queued_for_deletion()


## Load a game, but ask first over a screen if that would cost the player something. If it isn't
## possible, failed is called with the reason.
static func load_game(screen: Node, head: Dictionary, lost_run: String, failed: Callable) -> void:
	var tree := screen.get_tree()
	var go := func() -> void:
		var problem := GameRun.resume(tree, head)
		if problem != "":
			failed.call(problem)
		elif is_open():
			# A game starts paused, so that is what this leaves behind.
			_open._was_paused = true
			_open.close()
	if SavedGames.problem(head) != "":
		failed.call(SavedGames.problem(head))
		return
	var losses := PackedStringArray()
	if lost_run != "":
		losses.append(lost_run)
	var campaign := GameRun.lost_campaign(head)
	if campaign != "":
		losses.append(campaign + " It goes back to when this game was saved, for good.")
	if losses.is_empty():
		go.call()
		return
	ConfirmWindow.ask(
		screen, "Load this game?", " ".join(losses), "Load it", "Stay here", go)


## A time in play, in words.
static func duration(seconds: float) -> String:
	var minutes := int(seconds / 60.0)
	if minutes >= 60:
		return "%d h %d min" % [minutes / 60, minutes % 60]
	return "%d min" % minutes if minutes > 0 else "%d seconds" % int(seconds)


func _ready() -> void:
	# Below the Handbook, like the other windows.
	layer = 40
	make_plate(WINDOW_SIZE, "Saved games")
	plate.screens = [Rect2(EDGE, HEAD_HEIGHT, -EDGE, -EDGE)]
	var top := HEAD_HEIGHT + 10.0
	if saver.is_valid():
		_build_saving(top)
		top += 42.0
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = EDGE + 10.0
	scroll.offset_right = -EDGE - 8.0
	scroll.offset_top = top
	scroll.offset_bottom = -EDGE - 32.0
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	plate.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 0)
	scroll.add_child(_list)
	_foot = UiArt.label("", UiArt.TEXT_DIM)
	_foot.anchor_top = 1.0
	_foot.anchor_bottom = 1.0
	_foot.offset_left = EDGE + 14.0
	_foot.offset_top = -EDGE - 26.0
	plate.add_child(_foot)
	_refresh()


func _build_saving(y: float) -> void:
	_name = LineEdit.new()
	_name.max_length = SavedGames.LONGEST_NAME
	_name.position = Vector2(EDGE + 14.0, y)
	_name.size = Vector2(440.0, 32.0)
	_name.add_theme_font_override("font", UiArt.font(2))
	_name.add_theme_font_size_override("font_size", UiArt.font(2).fixed_size)
	_name.text_submitted.connect(func(_text: String) -> void: _save_typed())
	_name.text_changed.connect(_keep_readable)
	plate.add_child(_name)
	var button := add_right_button("Save", 10.0, _save_typed)
	button.position.y = y
	button.size.y = 32.0
	button.offset_left = -EDGE - 14.0 - 204.0
	button.offset_right = -EDGE - 14.0
	button.text = "Save this game"


func _refresh() -> void:
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var games := SavedGames.all()
	for head: Dictionary in games:
		_list.add_child(_make_row(head))
	if games.is_empty():
		_list.add_child(UiArt.label("No game is saved yet.", UiArt.TEXT_DIM))
	if _name != null:
		_name.text = _free_name(games)


## Its name and what it is about, with what can be done with it on the right.
func _make_row(head: Dictionary) -> Control:
	var row := Control.new()
	row.custom_minimum_size.y = ROW_HEIGHT
	var is_good := SavedGames.problem(head) == ""
	var title := UiArt.label(
		KIND_NAMES.get(head["kind"], head["name"]), UiArt.TEXT if is_good else UiArt.TEXT_DIM)
	title.position = Vector2(4.0, 6.0)
	row.add_child(title)
	var about := UiArt.label(_about(head), UiArt.TEXT_DIM)
	about.position = Vector2(4.0, 30.0)
	row.add_child(about)
	var line := ColorRect.new()
	line.color = UiArt.BRASS_DARK
	line.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	line.offset_top = -2.0
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(line)

	_add_choice(row, "Delete", 0, _ask_to_delete.bind(head))
	_add_choice(row, "Load", 1, func() -> void: load_game(self, head, loss, _say)).dimmed = not is_good
	if saver.is_valid() and head["kind"] == SavedGames.Kind.NAMED:
		_add_choice(row, "Replace", 2, _ask_to_replace.bind(head))
	return row


## Counted from the right.
func _add_choice(row: Control, text: String, place: int, action: Callable) -> ConsoleButton:
	var button := ConsoleButton.new()
	button.text = text
	button.anchor_left = 1.0
	button.anchor_right = 1.0
	button.offset_right = -12.0 - place * 102.0
	button.offset_left = button.offset_right - 98.0
	button.offset_top = 2.0
	button.offset_bottom = 28.0
	button.pressed.connect(action)
	row.add_child(button)
	return button


static func _about(head: Dictionary) -> String:
	if SavedGames.problem(head) != "":
		return "%s. From an older or newer version of the game." % _when(head["saved_at"])
	var parts := PackedStringArray([_when(head["saved_at"]), head["title"]])
	if head["is_debug"]:
		parts.append("debug mode")
	parts.append("wave %d" % head["wave"] if head["wave"] > 0 else "no contact yet")
	parts.append("%s played" % duration(head["played"]))
	return ", ".join(parts)


## A date and time as the player's clock shows it.
static func _when(unix_time: float) -> String:
	var bias: int = Time.get_time_zone_from_system()["bias"] * 60
	var then := Time.get_datetime_dict_from_unix_time(int(unix_time) + bias)
	var days := (int(Time.get_unix_time_from_system()) + bias) / 86400 - (int(unix_time) + bias) / 86400
	var day := "%d-%02d-%02d" % [then["year"], then["month"], then["day"]]
	if days == 0:
		day = "Today"
	elif days == 1:
		day = "Yesterday"
	return "%s %02d:%02d" % [day, then["hour"], then["minute"]]


## The title of the run with the first number that no game has yet.
func _free_name(games: Array[Dictionary]) -> String:
	var taken := games.map(func(head: Dictionary) -> String: return head["name"])
	var number := 1
	while "%s %d" % [GameRun.setup.title, number] in taken:
		number += 1
	return "%s %d" % [GameRun.setup.title, number]


## The game's letters are its own, so others can't be shown.
func _keep_readable(text: String) -> void:
	var kept := ""
	for letter: String in text:
		if letter == " " or PixelFont.GLYPHS.has(letter):
			kept += letter
	if kept != text:
		var at := _name.caret_column
		_name.text = kept
		_name.caret_column = maxi(at - text.length() + kept.length(), 0)


func _save_typed() -> void:
	var title := _name.text.strip_edges()
	if title == "":
		_say("Give it a name first.")
		return
	for head: Dictionary in SavedGames.all():
		if head["kind"] == SavedGames.Kind.NAMED and head["name"] == title:
			_ask_to_replace(head)
			return
	_save(title)


func _save(title: String, over: String = "") -> void:
	var problem: String = saver.call(title, SavedGames.Kind.NAMED, over)
	if problem != "":
		_say(problem)
		return
	loss = ""
	_name.release_focus()
	_refresh()
	_foot.text = "%s is saved." % title
	_foot.add_theme_color_override("font_color", UiArt.GREEN)


func _ask_to_replace(head: Dictionary) -> void:
	ConfirmWindow.ask(
		self, "Replace this game?",
		"%s from %s is lost for good. The game you are playing takes its place." % [
			head["name"], _when(head["saved_at"])],
		"Replace it", "Keep it", _save.bind(head["name"], head["path"]))


func _ask_to_delete(head: Dictionary) -> void:
	ConfirmWindow.ask(
		self, "Delete this game?", "%s from %s is lost for good." % [
			KIND_NAMES.get(head["kind"], head["name"]), _when(head["saved_at"])],
		"Delete it", "Keep it", func() -> void:
			SavedGames.delete(head["path"])
			_refresh())


func _say(problem: String) -> void:
	_foot.text = problem
	_foot.add_theme_color_override("font_color", UiArt.RED)


## Every key belongs to the window while it is open, and letters to the name being typed.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and _name != null and _name.has_focus():
		if not _name.get_global_rect().has_point(event.position):
			_name.release_focus()
		return
	if not event is InputEventKey:
		return
	var key := event as InputEventKey
	var is_typing := _name != null and _name.has_focus()
	if is_typing and key.keycode != KEY_ESCAPE and (key.keycode < KEY_F1 or key.keycode > KEY_F35):
		return
	get_viewport().set_input_as_handled()
	if key.pressed and not key.echo and key.keycode in [KEY_ESCAPE, KEY_F5]:
		close()
