## SectorScreen — the campaign between runs: the worlds of the sector and how they connect,
## what is in orbit, and buttons to send an expedition, build on held worlds and pick
## doctrines. It only shows Campaign.current and calls it; the rules are there.
extends Control

## Where the quartermaster talks, from the left and the bottom: between the worlds.
const COMMS_LEFT: float = 124.0
const COMMS_ROOM: float = 112.0
const SIDE_WIDTH: float = 488.0
## What the side panel takes of the window, with room at the edge and beside it as in the HUD.
const SIDE_ROOM: float = SIDE_WIDTH + HUD.EDGE
const TOP_HEIGHT: float = HUD.TOP_HEIGHT
const BOTTOM_HEIGHT: float = 120.0
const EDGE: float = 24.0
## From the edge of the side panel to what is in it, and how wide that is.
const INSET: float = 26.0
const WIDTH: float = SIDE_WIDTH - INSET * 2.0
## Where the values of facts start, behind their names.
const VALUE_X: float = 112.0
const NEWS_LINE: float = 26.0
## A longer line in the slip about a doctrine or technology is wrapped.
const HINT_WIDTH: float = 520.0
const WORLD_RADIUS: float = 17.0
const HELD_COLOR := Color(0.4, 0.85, 1.0)
const RISING_COLOR := Color(1.0, 0.35, 0.25)
## Natives stronger than this count as dangerous, and as very dangerous.
const HARD: float = 1.2
const VERY_HARD: float = 1.6
## The strength that fills the bar.
const FULL_BAR: float = 2.5

var _campaign: Campaign = null
var _chosen: World = null
var _cargo: Dictionary = {}
var _map: Control = null
var _news: Control = null
var _top: Control = null
var _assets: VBoxContainer = null
## What the doctrine or infrastructure under the cursor does.
var _hint: FramedPanel = null
var _side: FramedPanel = null
var _scroll: ScrollContainer = null
## What is in the side panel. It scrolls if there is more than fits.
var _page: Control = null
## Always in sight below it: the cargo, warnings and the button to launch.
var _footer: Control = null
var _comms: CommsPanel = null
var _talked_about: TutorialStep = null
var _launch: ConsoleButton = null
## Which of the two the next thing goes in, and how far down.
var _target: Control = null
var _next_y: float = 0.0


func _ready() -> void:
	MenuMusic.begin(get_tree())
	if Campaign.current == null:
		Campaign.current = Campaign.load_saved()
	if Campaign.current == null:
		Campaign.begin_new()
	_campaign = Campaign.current

	# The map is on the drone feed, below the panels, so clicks on it must get through to there.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var feed := DroneFeed.make_picture_layer()
	add_child(feed)
	var back := ColorRect.new()
	back.color = UiArt.SCREEN
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	feed.add_child(back)

	_map = Control.new()
	_map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map.offset_right = -SIDE_ROOM
	_map.offset_top = TOP_HEIGHT
	_map.offset_bottom = -BOTTOM_HEIGHT
	_map.draw.connect(_draw_map)
	_map.gui_input.connect(_on_map_input)
	feed.add_child(_map)
	_news = Control.new()
	_news.position = Vector2(EDGE, TOP_HEIGHT + 10.0)
	_news.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_news)

	var bar := FramedPanel.new()
	bar.anchor_right = 1.0
	bar.offset_left = HUD.EDGE
	bar.offset_right = -HUD.EDGE
	bar.offset_top = -UiArt.FRAME
	bar.offset_bottom = TOP_HEIGHT
	bar.screens = [Rect2(12.0, 11.0, -278.0, 32.0)]
	add_child(bar)
	_top = Control.new()
	_top.texture_filter = UiArt.FILTER
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.position = Vector2.ONE * UiArt.FRAME
	_top.draw.connect(_draw_top)
	bar.add_child(_top)

	var leave := ConsoleButton.new()
	leave.text = "Main menu"
	leave.anchor_left = 1.0
	leave.anchor_right = 1.0
	leave.offset_left = -138.0
	leave.offset_right = -14.0
	leave.offset_top = 11.0
	leave.offset_bottom = 41.0
	leave.pressed.connect(func() -> void: GameRun.open_menu(get_tree()))
	bar.add_child(leave)

	var handbook := HandbookWindow.open_button(get_tree())
	handbook.anchor_left = 1.0
	handbook.anchor_right = 1.0
	handbook.offset_left = -265.0
	handbook.offset_right = -141.0
	handbook.offset_top = 11.0
	handbook.offset_bottom = 41.0
	bar.add_child(handbook)

	_side = FramedPanel.new()
	_side.anchor_left = 1.0
	_side.anchor_right = 1.0
	_side.anchor_bottom = 1.0
	_side.offset_left = -SIDE_ROOM
	_side.offset_right = -HUD.EDGE
	_side.offset_top = TOP_HEIGHT + HUD.EDGE
	_side.offset_bottom = -HUD.EDGE
	_side.screens = [Rect2(12.0, 12.0, -12.0, -12.0)]
	add_child(_side)
	_scroll = ScrollContainer.new()
	_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 14)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_side.add_child(_scroll)
	_page = Control.new()
	_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_page)
	_footer = Control.new()
	_footer.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_footer.offset_left = 14.0
	_footer.offset_right = -14.0
	_side.add_child(_footer)
	_launch = ConsoleButton.new()
	_launch.text = "Launch the expedition"
	_launch.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_launch.offset_left = EDGE
	_launch.offset_right = -EDGE
	_launch.offset_top = -56.0
	_launch.offset_bottom = -22.0
	_launch.pressed.connect(func() -> void:
		GameRun.is_debug = false
		GameRun.begin(get_tree(), _campaign.launch(_chosen, _cargo)))
	_side.add_child(_launch)

	_assets = VBoxContainer.new()
	_assets.anchor_top = 1.0
	_assets.anchor_bottom = 1.0
	_assets.anchor_right = 1.0
	_assets.offset_left = EDGE
	_assets.offset_right = -SIDE_ROOM - EDGE
	_assets.offset_top = 6.0 - BOTTOM_HEIGHT
	_assets.add_theme_constant_override("separation", 4)
	_assets.minimum_size_changed.connect(_fit_assets)
	add_child(_assets)

	_choose(_first_choice())


## The world of the expedition that is still out, or else one that needs help or can be reached.
func _first_choice() -> World:
	if _campaign.expedition >= 0:
		return _campaign.worlds[_campaign.expedition]
	if _campaign.rising_world() != null:
		return _campaign.rising_world()
	for world: World in _campaign.worlds:
		if not world.is_held() and _campaign.is_in_reach(world):
			return world
	return _campaign.worlds.back()


func _choose(world: World) -> void:
	_chosen = world
	_refresh()


func _refresh() -> void:
	_top.queue_redraw()
	_show_assets()
	_show_news()
	_clear(_page)
	_clear(_footer)
	_launch.visible = false
	_target = _page
	_next_y = 12.0
	if _campaign.outcome != Campaign.Outcome.NONE:
		_show_outcome()
	elif not _campaign.offers.is_empty():
		_show_offer()
	elif not _campaign.researched.is_empty():
		_show_researched()
	else:
		_show_world()
	_map.queue_redraw()


## Put what comes next in the footer.
func _begin_footer() -> void:
	_page.custom_minimum_size.y = _next_y
	_target = _footer
	_next_y = 6.0


## The footer is as high as what is in it, and the page gets the rest.
func _end_footer() -> void:
	var below := 62.0 if _launch.visible else 16.0
	_footer.offset_bottom = -below
	_footer.offset_top = -below - _next_y
	_scroll.offset_bottom = -below - _next_y


static func _clear(parent: Control) -> void:
	for child: Node in parent.get_children():
		parent.remove_child(child)
		child.queue_free()


# ---------------------------------------------------------------------------
# Around the map
# ---------------------------------------------------------------------------

## How far the campaign is, and what is in orbit with what comes in every cycle.
func _draw_top() -> void:
	var baseline := roundf(TOP_HEIGHT * 0.5 - 4.0 + UiArt.cap_height(2.0) * 0.5)
	var x := EDGE
	for part: Array in [
		["Cycle ", UiArt.TEXT_DIM], ["%d" % _campaign.cycle, UiArt.TEXT],
		["   Charters ", UiArt.TEXT_DIM],
		["%d" % _campaign.charters, UiArt.RED if _campaign.charters == 1 else UiArt.TEXT],
		["   Orbit ", UiArt.TEXT_DIM],
	]:
		x += UiArt.draw_text(_top, part[0], Vector2(x, baseline), part[1])
	var income := _campaign.income()
	for type: String in BuildingActions.CARGO:
		x = UiArt.draw_amount(
			_top, Vector2(x + 8.0, (TOP_HEIGHT - UiArt.ICON_SIZE.y) * 0.5 - 4.0), type,
			str(_campaign.stock.get(type, 0)), UiArt.TEXT)
		if income.get(type, 0) > 0:
			x += 6.0
			x += UiArt.draw_text(_top, "+%d" % income[type], Vector2(x, baseline), UiArt.GREEN)
		x += 8.0
	if not income.is_empty():
		UiArt.draw_text(_top, "each cycle", Vector2(x, baseline), UiArt.TEXT_DIM)


## The names of what helps every expedition. What each does shows when pointing at it.
func _show_assets() -> void:
	_hide_hint()
	_clear(_assets)
	_assets.offset_top = 6.0 - BOTTOM_HEIGHT
	_map.offset_bottom = -BOTTOM_HEIGHT
	_add_asset_names("Doctrines", _campaign.doctrines)
	_add_modifiers()
	_add_asset_names("Technologies", _campaign.kept)
	var built: Array[FactionAsset] = []
	for world: World in _campaign.worlds:
		if world.is_held() and world.asset != null:
			built.append(world.asset)
	_add_asset_names("Infrastructure", built)
	_fit_assets.call_deferred()


## There can be a lot of small modifiers, so all of them are in one slip.
func _add_modifiers() -> void:
	var held := _campaign.held_modifiers()
	if held.is_empty():
		return
	var lines: Array[EffectLine] = []
	for modifier: FactionAsset in held:
		lines.append_array(modifier.effects())
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 16)
	_assets.add_child(row)
	row.add_child(UiArt.label("Small modifiers", UiArt.TEXT_DIM))
	_add_hinted(row, "%d held" % _campaign.modifiers.size(), func(at: Control) -> void:
		_show_slip("Small modifiers", lines, at))


## The map makes room if there are more names than usual.
func _fit_assets() -> void:
	var more := maxf(_assets.get_combined_minimum_size().y + 12.0 - BOTTOM_HEIGHT, 0.0)
	_assets.offset_top = 6.0 - BOTTOM_HEIGHT - more
	_map.offset_bottom = -BOTTOM_HEIGHT - more
	_map.queue_redraw()


func _add_asset_names(title: String, assets: Array) -> void:
	if assets.is_empty():
		return
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 16)
	row.add_theme_constant_override("v_separation", 0)
	_assets.add_child(row)
	row.add_child(UiArt.label(title, UiArt.TEXT_DIM))
	var counts: Dictionary = {}   # asset -> how many of it
	for asset: Resource in assets:
		counts[asset] = counts.get(asset, 0) + 1
	for asset: Resource in counts:
		var times: int = asset.picks if asset is FactionAsset else 1
		var many := " x %d" % maxi(counts[asset], times) if maxi(counts[asset], times) > 1 else ""
		_add_hinted(row, asset.display_name + many, func(at: Control) -> void: _show_hint(asset, at))


## A name that show is called for, with its label, when the cursor is on it.
func _add_hinted(row: Control, text: String, show: Callable) -> void:
	var label := UiArt.label(text, UiArt.TEXT)
	label.mouse_filter = Control.MOUSE_FILTER_STOP
	label.mouse_entered.connect(func() -> void:
		label.add_theme_color_override("font_color", UiArt.INK)
		show.call(label))
	label.mouse_exited.connect(func() -> void:
		label.add_theme_color_override("font_color", UiArt.TEXT)
		_hide_hint())
	row.add_child(label)


## For a doctrine, a piece of infrastructure or a technology.
func _show_hint(asset: Resource, at: Control) -> void:
	var lines: Array[EffectLine] = []
	if asset is TechData:
		lines.append(EffectLine.new(asset.description, true))
		if asset.needs_level > 0:
			lines.append(EffectLine.new(_wait_of(asset), false))
	else:
		lines = asset.effects()
	_show_slip(asset.display_name, lines, at)


func _show_slip(title: String, lines: Array[EffectLine], at: Control) -> void:
	_hide_hint()
	_hint = FramedPanel.new()
	_hint.is_slip = true
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hint)   # a wrapped line only knows its height in there
	var y := 16.0
	var width := 0.0
	for i: int in range(-1, lines.size()):
		var label := UiArt.label(
			title if i < 0 else lines[i].text,
			UiArt.INK if i < 0 else lines[i].color())
		label.position = Vector2(18.0, y)
		var room := minf(UiArt.text_width(label.text), HINT_WIDTH)
		if UiArt.text_width(label.text) > HINT_WIDTH:
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_hint.add_child(label)
		label.size.x = room
		y += maxf(label.get_minimum_size().y, 24.0)
		width = maxf(width, room)
	_hint.size = Vector2(width + 36.0, y + 14.0)
	_hint.position = Vector2(
		minf(at.global_position.x, _map.size.x - _hint.size.x - 8.0),
		maxf(at.global_position.y - _hint.size.y - 4.0, 4.0))


func _hide_hint() -> void:
	if _hint != null:
		_hint.queue_free()
		_hint = null


## What happened since the last expedition, above the map, which makes room for it.
func _show_news() -> void:
	_clear(_news)
	var news := _campaign.news if _campaign.outcome == Campaign.Outcome.NONE else ([] as Array[String])
	for i: int in range(news.size()):
		var label := UiArt.label(news[i], UiArt.RED)
		label.position.y = i * NEWS_LINE
		_news.add_child(label)
	_map.offset_top = TOP_HEIGHT + news.size() * NEWS_LINE


# ---------------------------------------------------------------------------
# The side panel
# ---------------------------------------------------------------------------

func _show_outcome() -> void:
	var is_won := _campaign.outcome == Campaign.Outcome.WON
	_add_text("THE SECTOR IS YOURS" if is_won else "THE LAST CHARTER IS GONE", UiArt.GREEN if is_won else UiArt.RED)
	_add_text(
		"The Cradle has fallen in cycle %d. The rim is settled." % _campaign.cycle if is_won
		else "Nobody will pay for another expedition. The worlds go back to the locals."
	)
	_add_button("New campaign", func() -> void:
		NewCampaignWindow.open(self, func() -> void:
			_campaign = Campaign.current
			_cargo.clear()
			_choose(_first_choice())))
	_begin_footer()
	_end_footer()


func _show_offer() -> void:
	var has_doctrines := _campaign.offers[0].doctrine != null
	_add_title("Pick a doctrine" if has_doctrines else "Pick a modifier")
	if _campaign.has_just_learned():
		_show_note(_campaign.lesson().mission.tutorial, _campaign.lesson().mission.tutorial.homecoming)
	_add_text(
		"The world is captured. You get one of these three, with the small modifiers below it, for the rest of the campaign."
		if has_doctrines else
		"The uprising is over. You get one of these three for the rest of the campaign.", UiArt.TEXT_DIM)
	if not _campaign.owed.is_empty():
		_add_text("%d more to pick after this one." % _campaign.owed.size(), UiArt.TEXT_DIM)
	for offer: DoctrineOffer in _campaign.offers:
		_next_y += 8.0
		var main := offer.doctrine if has_doctrines else offer.modifiers[0]
		_add_button(main.display_name, func() -> void:
			_campaign.pick(offer)
			_choose(_first_choice()))
		if has_doctrines:
			_add_text(main.rule_text() + ".", UiArt.GREEN)
			if main.needs_text() != "":
				_add_text(main.needs_text(), UiArt.TEXT)
			_add_text(main.description, UiArt.TEXT_DIM)
		for modifier: FactionAsset in offer.modifiers:
			var held := _campaign.modifiers.count(modifier)
			_add_text("+ %s%s" % [modifier.at_pick(1).rule_text(), (
				". In all: %s" % _campaign.after_pick(modifier).amount_text() if held > 0 else "")],
				UiArt.TEXT)
	_begin_footer()
	_end_footer()


## One of the technologies of the last expedition is known from the start from now on.
func _show_researched() -> void:
	_add_title("Keep a technology")
	_add_text("Pick one that you researched there. For the rest of this campaign you know it from the start of every expedition.", UiArt.TEXT_DIM)
	var closed: Array[TechData] = []
	for tech: TechData in _campaign.researched:
		if not _campaign.can_keep(tech):
			closed.append(tech)
			continue
		_next_y += 8.0
		_add_button(tech.display_name, func() -> void:
			_campaign.keep(tech)
			_choose(_first_choice()))
		_add_text(tech.description, UiArt.TEXT_DIM)
		if tech.needs_level > 0:
			_add_text(_wait_of(tech), UiArt.TEXT_DIM)
	if not closed.is_empty():
		_add_heading("Not yet")
		for tech: TechData in closed:
			_add_text("%s: keep %s first." % [tech.display_name, " and ".join(
				_campaign.missing_for(tech).map(
					func(needed: TechData) -> String: return needed.display_name))], UiArt.TEXT_DIM)
	_begin_footer()
	_end_footer()


static func _wait_of(tech: TechData) -> String:
	return "Counts once the Town Hall has level %d." % tech.needs_level


func _show_world() -> void:
	var world := _chosen
	var is_target := not world.is_held() or world.is_rising()
	_add_title(world.name)
	_show_status(world)
	if not world.is_held():
		_add_text(world.type.description, UiArt.TEXT_DIM)
	if _campaign.is_lesson(world):
		_show_note(world.mission.tutorial, world.mission.tutorial.departure)
	_next_y += 4.0
	var yields := _campaign.yields_of(world)
	if not yields.is_empty():
		_add_fact("Each cycle", AmountRow.of(yields, "+"))
	if not is_target:
		_show_infrastructure(world)
		return
	var mission := world.next_mission()
	if not mission.reward.is_empty():
		_add_fact("Reward", AmountRow.of(mission.reward, "+"))

	_add_heading("Mission: %s" % mission.display_name, mission.mode.display_name)
	for brief: String in mission.briefs(_campaign.shipping_of(world)):
		_add_text(brief)

	_add_heading("Locals: %s" % world.civilization.display_name)
	_add_strength(_campaign.danger_of(world))
	_add_right(str(_campaign.settlements_of(world)), UiArt.TEXT)
	_add_text("Settlements", UiArt.TEXT_DIM)
	_add_right(_campaign.difficulty.display_name, UiArt.TEXT)
	_add_text("Difficulty", UiArt.TEXT_DIM)
	_add_text(world.civilization.tactics, UiArt.TEXT_DIM)
	var answer := world.civilization.answer
	_add_text("What helps: %s" % answer, UiArt.GREEN)
	_show_departure(world)


## What to do. The quartermaster talks about it once, over the map.
func _show_note(tutorial: TutorialData, note: TutorialStep) -> void:
	_add_text(note.detail, UiArt.INK)
	if _talked_about == note:
		return
	_talked_about = note
	if _comms == null:
		_comms = CommsPanel.new()
		add_child(_comms)
		_comms.position = Vector2(COMMS_LEFT, size.y - COMMS_ROOM)
	_comms.say(tutorial.speaker, note.lines)


## The kind of world on the left, and how it stands on the right.
func _show_status(world: World) -> void:
	var status := "Out of reach"
	var color := UiArt.TEXT_DIM
	if world.is_rising():
		status = "Uprising"
		color = UiArt.RED
	elif world.is_held():
		status = "Held"
		color = HELD_COLOR
	elif _campaign.is_in_reach(world):
		status = "In reach"
		color = UiArt.GREEN
	if world.type.display_name != world.name:
		_add_right(status, color)
		_add_text(world.type.display_name)
	else:
		_add_text(status, color)


## Cargo and warnings, right above the button to launch.
func _show_departure(world: World) -> void:
	_begin_footer()
	var problem := _campaign.problem(world)
	var rising := _campaign.rising_world()
	_launch.visible = problem == ""
	_launch.text = "Launch the expedition"
	if problem != "":
		_add_text(problem, UiArt.RED)
	elif _campaign.expedition >= 0:
		var game := SavedGames.of_expedition(_campaign)
		if not game.is_empty():
			_add_button("Go on with the expedition", func() -> void:
				var refusal := GameRun.resume(get_tree(), game)
				if refusal != "":
					_begin_footer()
					_add_text(refusal, UiArt.RED)
					_end_footer())
			_launch.text = "Start the expedition over"
		_add_text("%s starts over as it was sent%s" % [
			"It is saved. Otherwise it" if not game.is_empty() else "It was broken off, and",
			", with:" if not _campaign.expedition_cargo.is_empty() else ", without cargo.",
		])
		if not _campaign.expedition_cargo.is_empty():
			_add_row(AmountRow.of(_campaign.expedition_cargo), 0.0)
	else:
		_add_heading("Cargo", "up to %d each" % _campaign.cargo_limit())
		for i: int in range(BuildingActions.CARGO.size()):
			_add_cargo(BuildingActions.CARGO[i], Vector2(
				INSET - 14.0 + (i % 2) * (WIDTH * 0.5 + 8.0), _next_y + (i / 2) * 32.0))
		_next_y += ceilf(BuildingActions.CARGO.size() * 0.5) * 32.0
		if rising == world:
			_add_text("Defend it now, or you lose it%s." % (
				" and its %s" % world.asset.display_name if world.asset != null else ""), UiArt.RED)
		elif rising != null:
			_add_text("If you go here now, you lose %s." % rising.name, UiArt.RED)
	_end_footer()


func _add_cargo(type: String, at: Vector2) -> void:
	var most := mini(_campaign.cargo_limit(), _campaign.stock.get(type, 0))
	_cargo[type] = mini(_cargo.get(type, 0), most)
	var amount := AmountRow.new()
	amount.add(type, str(_cargo[type]), UiArt.TEXT if _cargo[type] > 0 else UiArt.TEXT_DIM)
	amount.position = at + Vector2(0.0, 3.0)
	_target.add_child(amount)
	for by: int in [-1, 1]:
		var button := _add_button_at("+" if by > 0 else "-", Vector2(
			at.x + WIDTH * 0.5 - (40.0 if by > 0 else 74.0), at.y
		), 32.0, func() -> void:
			_cargo[type] = clampi(_cargo[type] + by * _campaign.recipe.cargo_step, 0, most)
			_refresh())
		button.dimmed = _cargo[type] >= most if by > 0 else _cargo[type] <= 0


func _show_infrastructure(world: World) -> void:
	if world.asset != null:
		_add_heading("Infrastructure: %s" % world.asset.display_name)
		_add_effects(world.asset)
	else:
		_add_heading("Build one of these", "from orbit")
		for asset: FactionAsset in _campaign.recipe.infrastructure:
			var button := _add_button(asset.display_name, func() -> void: _build(world, asset))
			button.dimmed = asset.cost.keys().any(
				func(type: String) -> bool: return _campaign.stock.get(type, 0) < asset.cost[type])
			_add_effects(asset)
			_add_fact("Costs", AmountRow.of(asset.cost, "", _campaign.stock))
			_next_y += 4.0
	_begin_footer()
	_end_footer()


func _build(world: World, asset: FactionAsset) -> void:
	var refusal := _campaign.build(world, asset)
	_refresh()
	if refusal != "":
		_begin_footer()
		_add_text(refusal, UiArt.RED)
		_end_footer()


## With what it was before, if it only gets stronger.
func _add_effects(asset: FactionAsset, before: FactionAsset = null) -> void:
	var effects := asset.effects()
	for i: int in range(effects.size()):
		var text := effects[i].text
		var old := before.effects()[i].text if before != null else text
		if old != text and old.contains("%"):
			text += ", up from %s" % old.get_slice(" ", 0)
		_add_text(text, effects[i].color())


func _add_title(text: String) -> void:
	_add_text(text, UiArt.INK, 3.0)


## The name of a part, with a line above it and maybe a note on the right.
func _add_heading(text: String, note: String = "") -> void:
	_next_y += 6.0
	var line := ColorRect.new()
	line.color = UiArt.TRACE
	line.position = Vector2(INSET - 14.0, _next_y)
	line.size = Vector2(WIDTH, 2.0)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target.add_child(line)
	_next_y += 8.0
	if note != "":
		_add_right(note, UiArt.TEXT_DIM)
	_add_text(text, UiArt.INK)


## A note at the right end of the next line.
func _add_right(text: String, color: Color) -> void:
	var label := UiArt.label(text, color)
	label.position = Vector2(INSET - 14.0 + WIDTH - UiArt.text_width(text), _next_y)
	_target.add_child(label)


## A name in the left column with icons and amounts behind it.
func _add_fact(title: String, value: AmountRow) -> void:
	var label := UiArt.label(title, UiArt.TEXT_DIM)
	label.position = Vector2(INSET - 14.0, _next_y)
	_target.add_child(label)
	_add_row(value, VALUE_X)


func _add_row(row: AmountRow, x: float) -> void:
	row.position = Vector2(INSET - 14.0 + x, _next_y)
	_target.add_child(row)
	_next_y += AmountRow.HEIGHT + 4.0


## How strong the natives are, as a bar and in percent of normal.
func _add_strength(danger: float) -> void:
	var color := _strength_color(danger)
	_add_right("%d%%" % roundi(danger * 100.0), color)
	var bar := Control.new()
	bar.position = Vector2(INSET - 14.0 + VALUE_X, _next_y + 3.0)
	bar.size = Vector2(WIDTH - VALUE_X - 64.0, 14.0)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.draw.connect(func() -> void:
		UiArt.draw_bar(bar, Rect2(Vector2.ZERO, bar.size), minf(danger / FULL_BAR, 1.0), color))
	_target.add_child(bar)
	_add_text("Strength", UiArt.TEXT_DIM)


static func _strength_color(danger: float) -> Color:
	if danger > VERY_HARD:
		return UiArt.RED
	return UiArt.YELLOW if danger > HARD else UiArt.GREEN


func _add_text(text: String, color: Color = UiArt.TEXT, letters: float = 2.0) -> Label:
	var label := UiArt.label(text, color, letters)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_constant_override("line_spacing", 0)
	label.position = Vector2(INSET - 14.0, _next_y)
	label.size.x = WIDTH
	_target.add_child(label)
	_next_y += label.get_minimum_size().y + 4.0
	return label


func _add_button(text: String, action: Callable) -> ConsoleButton:
	var button := _add_button_at(text, Vector2(INSET - 14.0, _next_y), WIDTH, action)
	_next_y += 38.0
	return button


func _add_button_at(text: String, at: Vector2, width: float, action: Callable) -> ConsoleButton:
	var button := ConsoleButton.new()
	button.text = text
	button.position = at
	button.size = Vector2(width, 34.0 if width > 40.0 else 28.0)
	button.pressed.connect(action)
	_target.add_child(button)
	return button


# ---------------------------------------------------------------------------
# The map
# ---------------------------------------------------------------------------

## The outermost worlds are on the left, and the last one on the right.
func _place_of(world: World) -> Vector2:
	var recipe := _campaign.recipe
	var across := (world.ring + 0.5) / (recipe.rings + 1)
	var down := 0.5
	if world.ring < recipe.rings:
		down = (world.place + 0.5) / recipe.worlds_per_ring
		# A little out of line, the same way every time.
		var shift := RandomNumberGenerator.new()
		shift.seed = world.run_seed
		across += shift.randf_range(-0.03, 0.03)
		down += shift.randf_range(-0.06, 0.06)
	return Vector2(across, down) * _map.size


func _draw_map() -> void:
	var stars := RandomNumberGenerator.new()
	stars.seed = _campaign.campaign_seed
	for i: int in range(160):
		var at := Vector2(stars.randf(), stars.randf()) * _map.size
		_map.draw_rect(Rect2(at.snapped(Vector2(2.0, 2.0)), Vector2(2.0, 2.0)), Color(1.0, 1.0, 1.0, stars.randf_range(0.1, 0.5)))
	for world: World in _campaign.worlds:
		for link: int in world.links:
			var color := HELD_COLOR if world.is_held() else Color(1.0, 1.0, 1.0, 0.18)
			_map.draw_line(_place_of(world), _place_of(_campaign.worlds[link]), color, 2.0)
	var font := UiArt.font(2)
	for world: World in _campaign.worlds:
		var at := _place_of(world)
		var can_go := not world.is_held() and _campaign.is_in_reach(world)
		var radius := WORLD_RADIUS * (1.6 if world.type == _campaign.recipe.last_world else 1.0)
		if world == _chosen:
			_map.draw_arc(at, radius + 9.0, 0.0, TAU, 40, UiArt.INK, 2.0)
		if world.is_held():
			_map.draw_arc(at, radius + 4.0, 0.0, TAU, 40, RISING_COLOR if world.is_rising() else HELD_COLOR, 3.0)
		var color := world.type.color if can_go or world.is_held() else world.type.color.darkened(0.55)
		_map.draw_circle(at, radius, color.darkened(0.35))
		_map.draw_circle(at - Vector2(radius, radius) * 0.18, radius * 0.78, color)
		# Each line with its color.
		var lines: Array[Array] = [
			[world.name, UiArt.TEXT if can_go or world.is_held() else UiArt.TEXT_DIM]]
		if world.asset != null:
			lines.append([world.asset.display_name, UiArt.TEXT_DIM])
		elif world.name != world.type.display_name:
			lines.append([world.type.display_name, UiArt.TEXT_DIM])
		if world.is_rising():
			lines.append(["UPRISING", UiArt.RED])
		elif can_go:
			var danger := _campaign.danger_of(world)
			lines.append(["%d%%" % roundi(danger * 100.0), _strength_color(danger)])
		for i: int in range(lines.size()):
			var width := UiArt.text_width(lines[i][0])
			var left := floorf(clampf(at.x - width * 0.5, 4.0, _map.size.x - width - 4.0))
			var top := floorf(at.y + radius + 11.0 + i * 20.0)
			# On a dark patch, so that no line crosses the letters.
			_map.draw_rect(Rect2(left - 4.0, top, width + 8.0, 20.0), Color(UiArt.SCREEN, 0.85))
			_map.draw_string(
				font, Vector2(left, top + 15.0), lines[i][0],
				HORIZONTAL_ALIGNMENT_LEFT, -1, font.fixed_size, lines[i][1])


func _on_map_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not event.pressed:
		return
	var at := TubeGlass.to_picture(event.global_position) - _map.global_position
	for world: World in _campaign.worlds:
		if _place_of(world).distance_to(at) <= WORLD_RADIUS * 1.8:
			_choose(world)
			return


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_F1:
		HandbookWindow.open(get_tree(), "The campaign")
	elif event.is_action_pressed("build_cancel"):
		GameRun.open_menu(get_tree())
