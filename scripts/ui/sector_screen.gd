## SectorScreen — the campaign between runs: the worlds of the sector and how they connect,
## what is in orbit, and buttons to send an expedition, build on held worlds and pick
## doctrines. It only shows Campaign.current and calls it; the rules are there.
extends Control

const SIDE_WIDTH: float = 460.0
const TOP_HEIGHT: float = 44.0
const EDGE: float = 24.0
## From the edge of what scrolls.
const INSET: float = 10.0
const LINE: float = 24.0
const WORLD_RADIUS: float = 17.0
const HELD_COLOR := Color(0.4, 0.85, 1.0)
const RISING_COLOR := Color(1.0, 0.35, 0.25)

var _campaign: Campaign = null
var _chosen: World = null
var _cargo: Dictionary = {}
var _map: Control = null
var _top: Label = null
var _assets: Label = null
var _side: FramedPanel = null
## What is in the side panel. It scrolls if there is more than fits.
var _page: Control = null
## Always in sight below it.
var _launch: ConsoleButton = null
var _message: Label = null
## Where the next thing in the side panel goes.
var _next_y: float = 0.0


func _ready() -> void:
	if Campaign.current == null:
		Campaign.current = Campaign.load_saved()
	if Campaign.current == null:
		Campaign.begin_new()
	_campaign = Campaign.current

	var back := ColorRect.new()
	back.color = UiArt.SCREEN
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)

	_map = Control.new()
	_map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map.offset_right = -SIDE_WIDTH
	_map.offset_top = TOP_HEIGHT
	_map.offset_bottom = -120.0
	_map.draw.connect(_draw_map)
	_map.gui_input.connect(_on_map_input)
	add_child(_map)

	var bar := FramedPanel.new()
	bar.rivets = false
	bar.anchor_right = 1.0
	bar.offset_bottom = TOP_HEIGHT
	add_child(bar)
	_top = UiArt.label()
	_top.position = Vector2(EDGE, 12.0)
	bar.add_child(_top)

	var leave := ConsoleButton.new()
	leave.text = "Main menu"
	leave.anchor_left = 1.0
	leave.anchor_right = 1.0
	leave.offset_left = -136.0
	leave.offset_right = -12.0
	leave.offset_top = 9.0
	leave.offset_bottom = 35.0
	leave.pressed.connect(func() -> void: GameRun.open_menu(get_tree()))
	bar.add_child(leave)

	var handbook := HandbookWindow.open_button(get_tree())
	handbook.anchor_left = 1.0
	handbook.anchor_right = 1.0
	handbook.offset_left = -268.0
	handbook.offset_right = -144.0
	handbook.offset_top = 9.0
	handbook.offset_bottom = 35.0
	bar.add_child(handbook)

	_side = FramedPanel.new()
	_side.anchor_left = 1.0
	_side.anchor_right = 1.0
	_side.anchor_bottom = 1.0
	_side.offset_left = -SIDE_WIDTH
	_side.offset_top = TOP_HEIGHT
	_side.screens = [Rect2(12.0, 12.0, -12.0, -12.0)]
	add_child(_side)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 14)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.offset_bottom = -62.0
	_side.add_child(scroll)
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
	_page = Control.new()
	_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_page)

	_assets = UiArt.label("", UiArt.TEXT_DIM)
	_assets.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_assets.anchor_top = 1.0
	_assets.anchor_bottom = 1.0
	_assets.anchor_right = 1.0
	_assets.offset_left = EDGE
	_assets.offset_right = -SIDE_WIDTH - EDGE
	_assets.offset_top = -114.0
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
	var stock := PackedStringArray()
	for type: String in BuildingActions.CARGO:
		stock.append("%s %d" % [Economy.display_name(type), _campaign.stock.get(type, 0)])
	_top.text = "Cycle %d  Charters %d  Orbit: %s" % [
		_campaign.cycle, _campaign.charters, ", ".join(stock)
	]
	var lines := PackedStringArray()
	var income := _campaign.income()
	lines.append("Every cycle: %s." % (
		Economy.describe(income) if not income.is_empty() else "nothing yet. Held worlds bring in resources"
	))
	for asset: FactionAsset in _campaign.assets():
		lines.append("%s (%s)" % [asset.display_name, asset.effect_text()])
	_assets.text = "  ".join(lines)

	for child: Node in _page.get_children():
		child.queue_free()
	_launch.visible = false
	_next_y = 12.0
	if _campaign.outcome != Campaign.Outcome.NONE:
		_show_outcome()
	elif not _campaign.offer.is_empty():
		_show_news()
		_show_offer()
	else:
		_show_news()
		_show_world()
	_message = _add_text("", UiArt.RED)
	_page.custom_minimum_size.y = _next_y + LINE
	_map.queue_redraw()


# ---------------------------------------------------------------------------
# The side panel
# ---------------------------------------------------------------------------

func _show_outcome() -> void:
	var is_won := _campaign.outcome == Campaign.Outcome.WON
	_add_text("THE SECTOR IS YOURS" if is_won else "THE LAST CHARTER IS GONE", UiArt.GREEN if is_won else UiArt.RED)
	_add_text(
		"The Cradle has fallen in cycle %d. The rim is settled." % _campaign.cycle if is_won
		else "Nobody will pay for another expedition. The worlds go back to the natives."
	)
	_add_button("New campaign", func() -> void:
		Campaign.begin_new()
		_campaign = Campaign.current
		_cargo.clear()
		_choose(_first_choice()))


func _show_news() -> void:
	for sentence: String in _campaign.news:
		_add_text(sentence, UiArt.RED)
	if not _campaign.news.is_empty():
		_next_y += 8.0


func _show_offer() -> void:
	_add_text("A new world is yours. Pick a doctrine for the rest of the campaign.", UiArt.GOLD)
	for doctrine: FactionAsset in _campaign.offer:
		_next_y += 8.0
		_add_button(doctrine.display_name, func() -> void:
			_campaign.pick_doctrine(doctrine)
			_choose(_first_choice()))
		for effect: EffectLine in doctrine.effects():
			_add_text(effect.text, effect.color())
		_add_text(doctrine.description, UiArt.TEXT_DIM)


func _show_world() -> void:
	var world := _chosen
	_add_text(world.name, UiArt.GOLD)
	var rising := _campaign.rising_world()
	if rising != null and _campaign.expedition < 0 and _campaign.problem(world) == "" and rising != world:
		_add_text("If you go here now, %s falls to its natives." % rising.name, UiArt.RED)
	if not world.is_held():
		_add_text("%s. %s" % [world.type.display_name, world.type.description], UiArt.TEXT_DIM)
	var yields := _campaign.yields_of(world)
	if not yields.is_empty():
		_add_text("Brings in %s every cycle." % Economy.describe(yields))
	if world.is_rising():
		_add_text("Its natives have risen up. Defend it with your next expedition, or you lose it%s." % (
			" and its %s" % world.asset.display_name if world.asset != null else ""
		), UiArt.RED)
	elif world.is_held():
		_show_infrastructure(world)
		return
	_add_text("Natives: %s, at %d%% of normal strength" % [
		world.civilization.display_name, roundi(_campaign.danger_of(world) * 100.0)
	])
	_add_text("%s What helps: %s" % [
		world.civilization.tactics, world.civilization.answer], UiArt.TEXT_DIM)
	var mission := world.next_mission()
	_add_text("Mission: %s (%s). %s" % [
		mission.display_name, mission.mode.display_name, mission.brief()
	])
	if not mission.reward.is_empty():
		_add_text("Reward: %s." % Economy.describe(mission.reward))
	var problem := _campaign.problem(world)
	if problem != "":
		_add_text(problem, UiArt.RED)
		return
	_next_y += 6.0
	if _campaign.expedition >= 0:
		_add_text("The expedition was broken off. It starts over as it was sent, with %s." % (
			Economy.describe(_campaign.expedition_cargo) if not _campaign.expedition_cargo.is_empty()
			else "no cargo"
		))
	else:
		_add_text("Cargo, at most %d of each:" % _campaign.cargo_limit())
		for type: String in BuildingActions.CARGO:
			_add_cargo_row(type)
	_launch.visible = true


func _add_cargo_row(type: String) -> void:
	var most := mini(_campaign.cargo_limit(), _campaign.stock.get(type, 0))
	_cargo[type] = mini(_cargo.get(type, 0), most)
	var row := UiArt.label("%s: %d of %d" % [
		Economy.display_name(type), _cargo[type], _campaign.stock.get(type, 0)
	])
	row.position = Vector2(INSET + 4.0, _next_y + 4.0)
	_page.add_child(row)
	for by: int in [-1, 1]:
		_add_button_at("+" if by > 0 else "-", Vector2(
			SIDE_WIDTH - EDGE - 14.0 - (32.0 if by > 0 else 68.0), _next_y
		), 32.0, func() -> void:
			_cargo[type] = clampi(_cargo[type] + by * _campaign.recipe.cargo_step, 0, most)
			_refresh())
	_next_y += 32.0


func _show_infrastructure(world: World) -> void:
	_add_text("The faction holds this world.", HELD_COLOR)
	if world.asset != null:
		_add_text("%s: %s." % [world.asset.display_name, world.asset.effect_text()])
		return
	_add_text("Build one of these here, out of the stockpile:")
	for asset: FactionAsset in _campaign.recipe.infrastructure:
		_add_button(asset.display_name, func() -> void:
			var refusal := _campaign.build(world, asset)
			_refresh()
			_message.text = refusal)
		_add_text("%s. Costs %s." % [
			asset.effect_text(), Economy.describe(asset.cost)
		], UiArt.TEXT_DIM)


func _add_text(text: String, color: Color = UiArt.TEXT) -> Label:
	var label := UiArt.label(text, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.position = Vector2(INSET + 4.0, _next_y)
	label.size.x = SIDE_WIDTH - EDGE * 2.0 - 8.0
	_page.add_child(label)
	_next_y += label.get_minimum_size().y + 6.0
	return label


func _add_button(text: String, action: Callable) -> void:
	_add_button_at(text, Vector2(INSET, _next_y), SIDE_WIDTH - EDGE * 2.0, action)
	_next_y += 38.0


func _add_button_at(text: String, at: Vector2, width: float, action: Callable) -> void:
	var button := ConsoleButton.new()
	button.text = text
	button.position = at
	button.size = Vector2(width, 34.0 if width > 40.0 else 28.0)
	button.pressed.connect(action)
	_page.add_child(button)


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
			_map.draw_arc(at, radius + 9.0, 0.0, TAU, 40, UiArt.GOLD, 2.0)
		if world.is_held():
			_map.draw_arc(at, radius + 4.0, 0.0, TAU, 40, RISING_COLOR if world.is_rising() else HELD_COLOR, 3.0)
		var color := world.type.color if can_go or world.is_held() else world.type.color.darkened(0.55)
		_map.draw_circle(at, radius, color.darkened(0.35))
		_map.draw_circle(at - Vector2(radius, radius) * 0.18, radius * 0.78, color)
		var lines: Array[String] = [world.name, world.type.display_name]
		if world.name == world.type.display_name:
			lines.pop_back()
		if world.asset != null:
			lines[1] = world.asset.display_name
		if world.is_rising():
			lines.append("UPRISING")
		for i: int in range(lines.size()):
			var width := font.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font.fixed_size).x
			var left := clampf(at.x - width * 0.5, 4.0, _map.size.x - width - 4.0)
			_map.draw_string(
				font, Vector2(left, at.y + radius + 24.0 + i * 20.0).floor(), lines[i],
				HORIZONTAL_ALIGNMENT_LEFT, -1, font.fixed_size,
				(UiArt.TEXT if can_go or world.is_held() else UiArt.TEXT_DIM) if i == 0 else (
					UiArt.RED if world.is_rising() and i == lines.size() - 1 else UiArt.TEXT_DIM)
			)


func _on_map_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not event.pressed:
		return
	for world: World in _campaign.worlds:
		if _place_of(world).distance_to(event.position) <= WORLD_RADIUS * 1.8:
			_choose(world)
			return


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_F1:
		HandbookWindow.open(get_tree(), "The campaign")
	elif event.is_action_pressed("build_cancel"):
		GameRun.open_menu(get_tree())
