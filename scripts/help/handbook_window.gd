## HandbookWindow — shows the Handbook over everything else: the contents on the left, an
## article on the right, and links from one to the next. Time stands still while it is open.
## Open it with HandbookWindow.open, from any screen.
class_name HandbookWindow
extends CanvasLayer

const WINDOW_SIZE := Vector2(1120.0, 720.0)
const LIST_WIDTH: float = 270.0
const HEAD_HEIGHT: float = 52.0
const EDGE: float = 14.0
const PREVIEW_WIDTH: float = 360.0
const PICTURE_SIZE := Vector2(120.0, 120.0)
const LINK_COLOR: Color = Color(0.45, 0.80, 1.0)
## Remembers that the first steps were shown.
const SEEN_PATH: String = "user://handbook_seen"

static var _open: HandbookWindow = null

var _was_paused: bool = false
## Titles, with the place in them.
var _visited: PackedStringArray = []
var _at: int = -1
var _open_chapter: String = ""

var _plate: FramedPanel = null
var _list: RichTextLabel = null
var _title: Label = null
var _text: RichTextLabel = null
var _portrait: Portrait = null
var _back: ConsoleButton = null
var _forward: ConsoleButton = null
var _preview: FramedPanel = null
var _preview_text: RichTextLabel = null


## Show an article, or the first steps if there is no such article.
static func open(tree: SceneTree, title: String = Handbook.START) -> void:
	if not is_open():
		_open = HandbookWindow.new()
		tree.root.add_child(_open)
	_open.show_article(title)


static func is_open() -> bool:
	return is_instance_valid(_open) and not _open.is_queued_for_deletion()


## Show the first steps to somebody who has never seen them.
static func welcome(tree: SceneTree) -> void:
	if FileAccess.file_exists(SEEN_PATH):
		return
	var file := FileAccess.open(SEEN_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string("yes")
		open(tree)


static func open_button(tree: SceneTree) -> ConsoleButton:
	var button := ConsoleButton.new()
	button.text = "Handbook"
	button.pressed.connect(func() -> void: open(tree))
	return button


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_was_paused = get_tree().paused
	get_tree().paused = true

	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.0, 0.0, 0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			close())
	add_child(shade)

	_plate = FramedPanel.new()
	_plate.set_anchors_preset(Control.PRESET_CENTER)
	var room := get_viewport().get_visible_rect().size - Vector2.ONE * 40.0
	var window_size := WINDOW_SIZE.min(room)
	_plate.offset_left = -window_size.x * 0.5
	_plate.offset_right = window_size.x * 0.5
	_plate.offset_top = -window_size.y * 0.5
	_plate.offset_bottom = window_size.y * 0.5
	_plate.screens = [
		Rect2(EDGE, HEAD_HEIGHT, LIST_WIDTH, -EDGE),
		Rect2(EDGE * 2.0 + LIST_WIDTH, HEAD_HEIGHT, -EDGE, -EDGE),
	]
	add_child(_plate)

	var head := UiArt.label("Handbook", UiArt.GOLD)
	head.position = Vector2(EDGE + 6.0, 20.0)
	_plate.add_child(head)
	_back = _add_button("Back", EDGE * 2.0 + LIST_WIDTH, func() -> void: _step(-1))
	_forward = _add_button("Forward", EDGE * 2.0 + LIST_WIDTH + 106.0, func() -> void: _step(1))
	var leave := _add_button("Close", 0.0, close)
	leave.anchor_left = 1.0
	leave.anchor_right = 1.0
	leave.offset_left = -EDGE - 100.0
	leave.offset_right = -EDGE

	_list = _add_text(Rect2(EDGE + 14.0, HEAD_HEIGHT + 14.0, LIST_WIDTH - 20.0, 0.0))
	_list.meta_underlined = false
	_list.anchor_right = 0.0
	_list.offset_right = EDGE + LIST_WIDTH - 6.0
	_list.meta_clicked.connect(_on_list_clicked)

	_title = UiArt.label("", UiArt.GOLD, 3)
	_title.position = Vector2(EDGE * 2.0 + LIST_WIDTH + 20.0, HEAD_HEIGHT + 18.0)
	_plate.add_child(_title)
	_portrait = Portrait.new()
	_portrait.size = PICTURE_SIZE
	_portrait.anchor_left = 1.0
	_portrait.anchor_right = 1.0
	_portrait.offset_left = -EDGE - 16.0 - PICTURE_SIZE.x
	_portrait.offset_right = -EDGE - 16.0
	_portrait.offset_top = HEAD_HEIGHT + 16.0
	_portrait.offset_bottom = HEAD_HEIGHT + 16.0 + PICTURE_SIZE.y
	_plate.add_child(_portrait)

	_text = _add_text(Rect2(EDGE * 2.0 + LIST_WIDTH + 20.0, HEAD_HEIGHT + 58.0, 0.0, 0.0))
	_text.meta_clicked.connect(func(title: Variant) -> void: show_article(title))
	_text.meta_hover_started.connect(_show_preview)
	_text.meta_hover_ended.connect(func(_meta: Variant) -> void: _preview.visible = false)

	_preview = FramedPanel.new()
	_preview.rivets = false
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview.screens = [Rect2(8.0, 8.0, -8.0, -8.0)]
	_preview.visible = false
	add_child(_preview)
	_preview_text = _make_text()
	_preview_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_text.fit_content = true
	_preview_text.scroll_active = false
	_preview_text.position = Vector2(18.0, 16.0)
	_preview_text.size.x = PREVIEW_WIDTH - 36.0
	_preview.add_child(_preview_text)


func _exit_tree() -> void:
	get_tree().paused = _was_paused


func close() -> void:
	queue_free()


## Every key belongs to the window while it is open. It is the last in the tree, so it is
## asked first.
func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		if not event.pressed or event.echo:
			return
		match (event as InputEventKey).keycode:
			KEY_ESCAPE, KEY_F1:
				close()
			KEY_BACKSPACE, KEY_LEFT:
				_step(-1)
			KEY_RIGHT:
				_step(1)
	elif event is InputEventMouseButton and event.pressed:
		match (event as InputEventMouseButton).button_index:
			MOUSE_BUTTON_XBUTTON1:
				_step(-1)
			MOUSE_BUTTON_XBUTTON2:
				_step(1)


func show_article(title: String) -> void:
	if Handbook.article(title) == null:
		title = Handbook.START
	if _at < 0 or _visited[_at] != title:
		_visited.resize(_at + 1)
		_visited.append(title)
		_at += 1
	_refresh()


func _step(by: int) -> void:
	if _at + by >= 0 and _at + by < _visited.size():
		_at += by
		_refresh()


func _refresh() -> void:
	var article := Handbook.article(_visited[_at])
	_back.dimmed = _at == 0
	_forward.dimmed = _at == _visited.size() - 1
	_preview.visible = false
	_title.text = article.title
	_portrait.visible = article.subject != null
	_portrait.show_type(article.subject)
	_text.offset_right = -EDGE - 24.0 - (PICTURE_SIZE.x if article.subject != null else 0.0)

	var linked: Dictionary = {}
	var paragraphs := PackedStringArray([_marked_up(article.summary, article.title, linked)])
	for section: PackedStringArray in article.sections:
		var heading := "[color=#%s]%s[/color]\n" % [UiArt.GOLD.to_html(false), section[0]] if section[0] != "" else ""
		paragraphs.append(heading + _marked_up(section[1], article.title, linked))
	_text.text = "\n\n".join(paragraphs)
	_text.scroll_to_line(0)
	_open_chapter = article.chapter
	_refresh_list()


## With links, and dots in front of the lines of a list.
func _marked_up(text: String, title: String, linked: Dictionary) -> String:
	var lines := PackedStringArray()
	for line: String in text.split("\n"):
		lines.append(
			"[indent]- %s[/indent]" % Handbook.with_links(line.substr(2), title, linked)
			if line.begins_with("- ") else Handbook.with_links(line, title, linked)
		)
	return "\n".join(lines).replace(
		"[url=", "[color=#%s][url=" % LINK_COLOR.to_html(false)
	).replace("[/url]", "[/url][/color]")


## The chapters, with the articles of the open one below it.
func _refresh_list() -> void:
	var lines := PackedStringArray()
	for chapter: String in Handbook.chapters():
		lines.append("[url=>%s][color=#%s]%s %s[/color][/url]" % [
			chapter, UiArt.GOLD.to_html(false), "-" if chapter == _open_chapter else "+", chapter
		])
		if chapter != _open_chapter:
			continue
		for article: HandbookArticle in Handbook.in_chapter(chapter):
			var color := UiArt.TEXT if article.title == _visited[_at] else UiArt.TEXT_DIM
			lines.append("   [url=%s][color=#%s]%s[/color][/url]" % [
				article.title, color.to_html(false), article.title
			])
	_list.text = "\n".join(lines)


func _on_list_clicked(meta: Variant) -> void:
	var target := str(meta)
	if target.begins_with(">"):
		_open_chapter = "" if _open_chapter == target.substr(1) else target.substr(1)
		_refresh_list()
	else:
		show_article(target)


## The beginning of an article, beside the link to it.
func _show_preview(title: Variant) -> void:
	var article := Handbook.article(title)
	_preview_text.text = "[color=#%s]%s[/color]\n%s" % [
		UiArt.GOLD.to_html(false), article.title, article.summary.replace("[", "[lb]")
	]
	_preview_text.size.y = 0.0
	_preview.size = Vector2(PREVIEW_WIDTH, _preview_text.get_content_height() + 34.0)
	var room := get_viewport().get_visible_rect().size - _preview.size
	var at := get_viewport().get_mouse_position() + Vector2(18.0, 22.0)
	_preview.position = at.min(room).floor()
	_preview.visible = true


func _add_button(text: String, x: float, action: Callable) -> ConsoleButton:
	var button := ConsoleButton.new()
	button.text = text
	button.position = Vector2(x, 13.0)
	button.size = Vector2(100.0, 30.0)
	button.pressed.connect(action)
	_plate.add_child(button)
	return button


## Right and bottom edges are those of the window.
func _add_text(area: Rect2) -> RichTextLabel:
	var result := _make_text()
	result.anchor_right = 1.0
	result.anchor_bottom = 1.0
	result.offset_left = area.position.x
	result.offset_top = area.position.y
	result.offset_right = -EDGE - 14.0
	result.offset_bottom = -EDGE - 12.0
	_plate.add_child(result)
	return result


static func _make_text() -> RichTextLabel:
	var result := RichTextLabel.new()
	result.bbcode_enabled = true
	result.focus_mode = Control.FOCUS_NONE
	result.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	result.add_theme_font_override("normal_font", UiArt.font(2))
	result.add_theme_font_size_override("normal_font_size", UiArt.font(2).fixed_size)
	result.add_theme_color_override("default_color", UiArt.TEXT)
	result.add_theme_constant_override("line_separation", 4)
	return result
