## SavesWindow — the saved games. The last quicksave and the last one that the game made by itself
## stand side by side at the top, and below them the player's own and the older ones. During a run
## it also saves that, under a new name or over an older game. main.gd opens it with what saves the run, and MainMenu without.
class_name SavesWindow
extends ModalWindow

const WINDOW_SIZE := Vector2(720.0, 660.0)
const CARD_HEIGHT: float = 158.0
const ROW_HEIGHT: float = 62.0
const KIND_NAMES: Dictionary = {
	SavedGames.Kind.QUICK: "Quicksave", SavedGames.Kind.AUTO: "Autosave",
	SavedGames.Kind.LEFT: "When you left",
}
## What the game saves by itself.
const SYSTEM_KINDS: Array = [SavedGames.Kind.AUTO, SavedGames.Kind.LEFT]

static var _open: SavesWindow = null

## Takes a name, a kind and maybe the path of a game to replace, and returns what went wrong.
## Not valid outside of a run.
var saver: Callable
## What loading costs the player of the run that is going on, or "".
var loss: String = ""

var _name: LineEdit = null
var _list: VBoxContainer = null
## The two at the top.
var _cards: Control = null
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
	_cards = Control.new()
	_cards.position = Vector2(EDGE + 10.0, top)
	_cards.size = Vector2(WINDOW_SIZE.x - (EDGE + 10.0) * 2.0, CARD_HEIGHT)
	plate.add_child(_cards)
	top += CARD_HEIGHT + 8.0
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
	for parent: Node in [_list, _cards]:
		for child: Node in parent.get_children():
			parent.remove_child(child)
			child.queue_free()
	var games := SavedGames.all()
	var quick := games.filter(func(head: Dictionary) -> bool:
		return head["kind"] == SavedGames.Kind.QUICK)
	var system := games.filter(func(head: Dictionary) -> bool: return head["kind"] in SYSTEM_KINDS)
	var own := games.filter(func(head: Dictionary) -> bool:
		return head["kind"] == SavedGames.Kind.NAMED)
	_add_card(0, "Last quicksave", "None yet. F6 makes one.", quick)
	_add_card(1, "Last system save", "None yet.", system)
	_add_section("Your saves", own)
	if own.is_empty():
		_list.add_child(UiArt.label("None yet.", UiArt.TEXT_DIM))
	if system.size() > 1:
		_add_section("Older system saves", system.slice(1))
	if _name != null:
		_name.text = _free_name(games)


## The newest of some games on a plate of its own, on the left or on the right.
func _add_card(place: int, title: String, missing: String, games: Array) -> void:
	var card := FramedPanel.new()
	card.rivets = false
	card.screens = [Rect2(8.0, 8.0, -8.0, -52.0)]
	card.size = Vector2((_cards.size.x - 10.0) * 0.5, CARD_HEIGHT)
	card.position.x = place * (card.size.x + 10.0)
	_cards.add_child(card)
	var lines: Array[Array] = [[title, UiArt.GOLD]]
	if games.is_empty():
		lines.append([missing, UiArt.TEXT_DIM])
	elif SavedGames.problem(games[0]) != "":
		lines.append([_when(games[0]["saved_at"]), UiArt.TEXT])
		lines.append(["From another version.", UiArt.TEXT_DIM])
	else:
		var head: Dictionary = games[0]
		var facts := _facts(head)
		lines.append([_when(head["saved_at"]), UiArt.TEXT])
		lines.append([", ".join(facts.slice(0, -1)), UiArt.TEXT_DIM])
		lines.append([facts[-1], UiArt.TEXT_DIM])
	for i: int in range(lines.size()):
		var label := UiArt.label(lines[i][0], lines[i][1])
		label.position = Vector2(16.0, 14.0 + i * 24.0)
		label.size.x = card.size.x - 32.0
		label.clip_text = true
		card.add_child(label)
	var button := ConsoleButton.new()
	button.text = "Load"
	button.position = Vector2(14.0, CARD_HEIGHT - 46.0)
	button.size = Vector2(card.size.x - 28.0, 32.0)
	button.dimmed = games.is_empty() or SavedGames.problem(games[0]) != ""
	button.pressed.connect(func() -> void:
		if games.is_empty():
			_say(missing)
		else:
			load_game(self, games[0], loss, _say))
	card.add_child(button)


func _add_section(title: String, games: Array) -> void:
	var heading := UiArt.label(title, UiArt.GOLD)
	heading.custom_minimum_size.y = 30.0
	heading.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_list.add_child(heading)
	for head: Dictionary in games:
		_list.add_child(_make_row(head))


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
	return "%s, %s" % [_when(head["saved_at"]), ", ".join(_facts(head))]


## Which run it is and how far along.
static func _facts(head: Dictionary) -> PackedStringArray:
	var parts := PackedStringArray([head["title"]])
	if head["is_debug"]:
		parts.append("debug mode")
	parts.append("wave %d" % head["wave"] if head["wave"] > 0 else "no contact yet")
	parts.append("%s played" % duration(head["played"]))
	return parts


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
