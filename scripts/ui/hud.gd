## HUD — the in-game interface, laid out like a classic 90s RTS: resources, the next wave and
## the menu along the top, and a console along the bottom with the minimap, the selected thing
## and a grid of command buttons. It leaves as much of the map open as it can: what is selected
## only shows while there is something. Built entirely in code.
## It only shows state and emits requests; main.gd decides what they do.
class_name HUD
extends CanvasLayer

signal build_requested(data: BuildingData)
## The player pressed a button of the selected buildings. BuildingActions says what it can be.
signal action_requested(action: EntityData)
## The player took a unit out of the selected building's queue.
signal cancel_training_requested(index: int)
signal demolish_requested
## A shape to draw walls in was picked.
signal wall_tool_requested(tool: BuildingPlacer.Tool)
## Circles should begin at the edge instead of the center, or the other way around.
signal from_edge_requested
## The player pressed one of the orders for the selected units.
signal order_requested(command: UnitOrders.Command)
## Call off an action. This never leaves a menu; that is back_requested.
signal cancel_requested
## Go back to the previous menu. This never calls off an action; that is cancel_requested.
signal back_requested
## An icon of what is selected was clicked; see Selection.pick.
signal selection_picked(things: Array, with_shift: bool)
signal pause_requested
## The player wants to start over; see GameMenu.
signal restart_requested(run_seed: int)
## The player wants to leave the run.
signal menu_requested
signal saves_requested
## The player has had enough of the tutorial.
signal end_lesson_requested
## The player pointed at a spot on the minimap.
signal location_picked(world_pos: Vector3)
## The player gave an order on the minimap, with whether it was a right click.
signal spot_ordered(world_pos: Vector3, is_right: bool)
signal idle_worker_requested
## The player wants the next wave to come now.
signal next_wave_requested
## The player wants to see the policies and orders.
signal government_requested

const TOP_HEIGHT: float = 40.0
## Seconds after which everything shown is brought up to date.
const REFRESH_INTERVAL: float = 0.1
const MARGIN: float = 12.0
## The panels stand on the edge of the window, with the outer side of their frame beyond it.
const BEYOND: float = UiArt.FRAME
const MINIMAP_SIZE: float = 200.0
## In a window much wider than high there is room for a larger one, see is_wide.
const WIDE_MINIMAP_SIZE: float = 300.0
const WIDE_ASPECT: float = 2.0
## How far the minimap reaches into the window, up and to the right.
const SIDE_HEIGHT: float = MINIMAP_SIZE + MARGIN * 2.0 - BEYOND
const BUTTON_SIZE := Vector2(64.0, 66.0)
const BUTTON_GAP: float = 3.0
const COLUMNS: int = 4
const ROWS: int = 2
## Command slots for buildings, orders and actions. After them comes a column for taking something
## away: demolishing, and calling off what is going on.
const BUILD_SLOTS: int = COLUMNS * ROWS
const DEMOLISH_SLOT: int = BUILD_SLOTS
## A page of the build menu can use the slot of the demolish button too, which is only there while a
## building is selected.
const PAGE_SLOTS: int = BUILD_SLOTS + 1
const CANCEL_SLOT: int = BUILD_SLOTS + 1
const SIDE_GAP: float = 8.0
const INNER_HEIGHT: float = BUTTON_SIZE.y * ROWS + BUTTON_GAP * (ROWS - 1)
## Going back has a place of its own before all other commands, far from Cancel. Nothing else ever
## uses either place, and both stay empty while there is nothing to go back to or call off.
const BACK_SIZE := Vector2(32.0, INNER_HEIGHT)
const CONSOLE_HEIGHT: float = INNER_HEIGHT + MARGIN * 2.0 - BEYOND
const CARD_WIDTH: float = (
	BACK_SIZE.x + SIDE_GAP + BUTTON_SIZE.x * (COLUMNS + 1) + BUTTON_GAP * (COLUMNS - 1) + SIDE_GAP
	+ MARGIN * 2.0 - BEYOND)
## What is selected fills the space between the two in the narrowest window, and no more.
const INFO_WIDTH: float = 1280.0 - SIDE_HEIGHT - CARD_WIDTH
const PORTRAIT_SIZE := Vector2(100.0, INNER_HEIGHT)
const RESOURCE_WIDTH: float = 84.0
const SUPPLIES_WIDTH: float = 106.0
const COUNT_WIDTH: float = 76.0
const BAR_BUTTON: float = 30.0
const CALL_WIDTH: float = 34.0
## Buttons for the units a building is training.
## Narrow enough for twelve in a row.
const QUEUE_BUTTON_SIZE := Vector2(42.0, 42.0)
const QUEUE_GAP: float = 2.0
const TOOLTIP_WIDTH: float = 360.0
const TOOLTIP_EDGE: float = 12.0
## Seconds for which F1 opens what a message told about.
const SUGGESTION_TIME: float = 15.0
## Height of a line of what a selected thing can do.
const STATS_LINE: float = 21.0
const STATS_TOP: float = 53.0
const TRACKER_WIDTH: float = 300.0

## Pages of the build menu, in button order: [category, icon, name, what is on it, key]. The
## letters of the buildings work next to these, so all must differ.
const CATEGORIES: Array[Array] = [
	[BuildingData.Category.CIVIC, "civic", "Civic", "Buildings that run and supply the settlement.", "I"],
	[BuildingData.Category.MILITARY, "military", "Military", "Buildings that raise your forces.", "M"],
	[BuildingData.Category.DEFENSIVE, "defensive", "Defensive", "Walls and towers that hold the locals back.", "D"],
]
## Orders for selected units, in button order: [command, icon, key, name, what it does].
## The keys and the order are those of Warcraft 3.
const UNIT_ORDERS: Array[Array] = [
	[UnitOrders.Command.MOVE, "move", "M", "Move",
		"Then click a spot. They don't stop to fight on the way. A right click does the same."],
	[UnitOrders.Command.STOP, "stop", "S", "Stop",
		"Drop everything and guard this spot. Workers wait for your next order."],
	[UnitOrders.Command.HOLD, "hold", "H", "Hold",
		"Stay exactly here, and only fight what comes within reach. Workers wait for your next order."],
	[UnitOrders.Command.ATTACK, "attack", "A", "Attack",
		"Then click a local to go after it, or a spot to go there and fight whatever is on the way."],
	[UnitOrders.Command.PATROL, "patrol", "P", "Patrol",
		"Then click a spot. They go back and forth between here and there, and fight whatever they meet."],
	[UnitOrders.Command.TURN, "turn", "T", "Turn",
		"Squads line up the other way around."],
	[UnitOrders.Command.DIG_IN, "dig_in", "D", "Dig in",
		"Then click a spot. They form a closed ring there that is harder to break and shoots further, but takes time to dig and to leave. Locals go for it like for a building."],
	[UnitOrders.Command.SHIELD_WALL, "shield_wall", "W", "Shield wall",
		"They stand shoulder to shoulder and close the way. They take less damage and never chase anybody, but walk slowly. Press it again to lower the shields."],
]
## Slot and letter of the button that opens the build menu while workers are selected. Orders go
## around it.
const BUILD_MENU_SLOT: int = 7
const BUILD_KEY: String = "B"
const DEMOLISH_KEY: String = "X"

## Open page when the menu shows the categories themselves.
const NO_CATEGORY: int = -1

## The shapes to draw walls in: tool, icon, key, name and what it does. They show in the last
## slots of the page while something that is drawn is being placed.
const WALL_TOOLS: Array[Array] = [
	[BuildingPlacer.Tool.LINE, "line", "N", "Line", "A straight line at any angle, in steps of %d degrees. Hold Shift to turn a corner." % WallShapes.ANGLE_STEP],
	[BuildingPlacer.Tool.CIRCLE, "circle", "E", "Circle", "A whole circle. With its center on a building, it goes evenly around that."],
	[BuildingPlacer.Tool.PART_CIRCLE, "part_circle", "P", "Part of a circle", "Set the center and where the wall starts. Then go around to where it ends, and click."],
]
## Switches between circles that begin at the center and at the edge. Its button comes right
## before the shapes.
const FROM_EDGE_KEY: String = "Q"

## Letter that upgrades the selected building.
const UPGRADE_KEY: String = "U"

## Where each resource comes from and what it is for.
const RESOURCE_HELP: Dictionary = {
	Economy.MONEY: "Comes in from the Town Hall, more when upgraded, and from Markets. Pays for nearly everything.",
	Economy.STONE: "Cut from rocks by a Stone Cutter. Builds walls and towers.",
	Economy.TIMBER: "Cut from trees by a Forestry Station. Builds towers and trains units.",
	Economy.SUPPLIES: "Used / available. Every unit takes up supplies. The Town Hall and Habitats provide them. If there are too few, everybody works and fights worse.",
	Economy.ORGANIC: "Taken from dead locals. Turned into abominations, and needed for some research.",
}

## Seconds a message stays before fading out.
const MESSAGE_TIME: float = 5.0
## Large words flash this often, take this many seconds to come or go, and then stay for a while.
const FLASHES: int = 3
const FLASH_TIME: float = 0.35
const FLASH_STAYS: float = 3.0
## Seconds in which a second press of Demolish does it.
const DEMOLISH_CONFIRM_TIME: float = 4.0
## Shortest time between two warnings that a building is under attack.
const ATTACK_WARNING_INTERVAL: float = 8.0
## How many alerts can be gone back to, and for how many milliseconds the next press goes on
## to the one before.
const MAX_ALERTS: int = 8
const ALERT_STEP_TIME: int = 3000

# Injected by main.gd before the refs are used. See setup().
var _camera_rig: CameraRig = null
var _placer: BuildingPlacer = null
var _selection: Selection = null
var _horde_manager: HordeManager = null
var _unit_manager: UnitManager = null
var _training: Training = null
var _construction: Construction = null
var _forestry: Forestry = null
var _gathering: Gathering = null
var _upgrades: Upgrades = null
var _improvements: Improvements = null
var _unit_orders: UnitOrders = null
var _repairs: Repairs = null
var _burning: BurningBodies = null
var _elevators: Elevators = null
var _lowering: Lowering = null
var _research: Research = null
var _government: Government = null
var _orbit: Orbit = null
var _tower_system: TowerSystem = null
## Null in debug mode.
var _mission: Mission = null
var _wave_spawner: WaveSpawner = null
var _town_hall: Node3D = null

var _root: Control = null
var _minimap: Minimap = null
var _route_preview: RoutePreview = null
var _portrait: Portrait = null

var _resource_labels: Dictionary = {}   # resource id -> Label
## Below each amount: what the thing pointed at or being placed would take, or else the upkeep.
var _drain_labels: Dictionary = {}      # resource id -> Label
var _icon_studio: IconStudio = null
var _wave_label: Label = null
## Only there in a mode in which waves can be called.
var _call_button: ConsoleButton = null
var _wave_clock: Control = null
## The numbers of units, locals and kills.
var _count_labels: Array[Label] = []
var _town_hall_bar: Control = null
var _paused_label: Label = null
var _message_label: Label = null
var _flash_label: Label = null

## Everything about what is selected.
var _info_panel: FramedPanel = null
var _name_label: Label = null
var _health_bar: Control = null
var _health_label: Label = null
var _stats_label: Label = null
var _placing_price: PriceRow = null
var _description_label: Label = null
## What is selected as icons, if it is more than one thing.
var _icons: SelectionIcons = null
## What the one selected unit or tower can do, what it goes for or is busy with, and its kills.
var _stat_tiles: StatTiles = null
## What a selected unit is doing.
var _doing: String = ""
## Lamps behind the name of a unit, for the upgrades of its type.
var _path_lamps: Control = null
var _aim_label: Label = null
var _kills_label: Label = null
var _queue_row: Control = null
var _queue_buttons: Array[ConsoleButton] = []
var _training_bar: Control = null

var _category_buttons: Dictionary = {}   # category -> ConsoleButton
var _category_types: Dictionary = {}     # category -> Array of BuildingData, in button order
var _build_buttons: Dictionary = {}      # BuildingData -> ConsoleButton
## Buttons for whatever the selected buildings can do.
var _action_buttons: Array[ConsoleButton] = []
## The open pages of their actions, the last one on top.
var _pages: Array[ActionPage] = []
## The type of building the pages belong to.
var _pages_of: BuildingData = null
var _open_category: int = NO_CATEGORY
var _order_buttons: Dictionary = {}      # UnitOrders.Command -> ConsoleButton
var _build_menu_button: ConsoleButton = null
## True while the build menu takes the place of the selected units' orders.
var _build_menu_of_units: bool = false
var _from_edge_button: ConsoleButton = null
var _wall_tool_buttons: Dictionary = {}  # BuildingPlacer.Tool -> ConsoleButton
var _back_button: ConsoleButton = null
var _demolish_button: ConsoleButton = null
## What a second click on Demolish would remove, and the seconds left for it.
var _to_demolish: Array[Node3D] = []
var _demolish_left: float = 0.0
var _cancel_button: ConsoleButton = null
var _pause_button: ConsoleButton = null
var _tooltip: FramedPanel = null
var _tooltip_title: Label = null
var _tooltip_key: Label = null
var _tooltip_body: Label = null
var _tooltip_price: PriceRow = null
## The price in the tooltip, or null.
var _pointed_price: Price = null
var _refresh_left: float = 0.0
var _tooltip_owner: Control = null
var _tracker: FramedPanel = null
var _minimap_panel: FramedPanel = null
var _command_panel: FramedPanel = null
var _tracker_title: Label = null
var _tracker_label: Label = null

## Title of the Handbook article that a message told about, and those told about so far.
var _suggestion: String = ""
var _suggested: Dictionary = {}
var _suggestion_left: float = 0.0
## Where the last alerts were, the newest first, and which one was looked at when.
var _alerts: Array[Vector3] = []
var _alert_at: int = 0
var _alert_seen_at: int = -ALERT_STEP_TIME
var _idle_button: ConsoleButton = null
var _government_button: ConsoleButton = null
var _is_tracker_hidden: bool = false
## What the player is asked to do right now, or null.
var task: PlayerTask = null
## For whoever has something to say to the player.
var comms: CommsPanel = null
var _task_list: TaskList = null
var _task_overlay: TaskOverlay = null
var _arrow: PointerArrow = null
var _kill_count: int = 0
var _message_left: float = 0.0
var _attack_warning_left: float = 0.0
var _shown_health: float = 1.0        # fraction, for the selected thing
var _town_hall_health: float = 1.0    # fraction
var _training_done: float = 0.0       # fraction


func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_icon_studio = IconStudio.new()
	add_child(_icon_studio)
	_build_top_bar()
	_build_minimap_panel()
	_build_info_panel()
	_build_command_panel()
	_build_messages()
	_build_tracker()
	_build_task()
	_build_tooltip()
	_arrange()
	_root.resized.connect(_arrange)

	Economy.changed.connect(_refresh_resources)
	BuildGrid.building_damaged.connect(_on_building_damaged)
	BuildGrid.building_destroyed.connect(_on_building_destroyed)
	_refresh_resources()


## Height of the strip along the top and of the console along the bottom that
## cover the map, in interface units.
static func covered_top() -> float:
	return TOP_HEIGHT


static func covered_bottom() -> float:
	return CONSOLE_HEIGHT


## In windows much wider than high, what is selected is in the middle, between the commands and the
## minimap in their corners, and the minimap is larger.
static func is_wide(window: Vector2) -> bool:
	return (
		window.x > window.y * WIDE_ASPECT
		and window.x >= INFO_WIDTH + 2.0 * maxf(CARD_WIDTH, _minimap_room(WIDE_MINIMAP_SIZE)))


## How much of the window the minimap takes, to the right and up, with its frame.
static func _minimap_room(map_size: float) -> float:
	return map_size + MARGIN * 2.0 - BEYOND


## Where the minimap, what is selected and the commands are, in a window of a size.
static func _minimap_area(window: Vector2) -> Rect2:
	var room := _minimap_room(WIDE_MINIMAP_SIZE if is_wide(window) else MINIMAP_SIZE)
	return Rect2(0.0, window.y - room, room, room)


static func _info_area(window: Vector2) -> Rect2:
	var left := window.x - CARD_WIDTH - INFO_WIDTH
	if is_wide(window):
		left = roundf((window.x - INFO_WIDTH) * 0.5)
	return Rect2(left, window.y - CONSOLE_HEIGHT, INFO_WIDTH, CONSOLE_HEIGHT)


static func _commands_area(window: Vector2) -> Rect2:
	return Rect2(window.x - CARD_WIDTH, window.y - CONSOLE_HEIGHT, CARD_WIDTH, CONSOLE_HEIGHT)


## True if an area of the screen shows any of the map, in a window of a size.
static func shows_map_in(area: Rect2, window: Vector2) -> bool:
	var open := Rect2(0.0, TOP_HEIGHT, window.x, window.y - TOP_HEIGHT)
	if not open.intersects(area, true):
		return false
	var shown := open.intersection(area)
	var info := _info_area(window)
	var commands := _commands_area(window)
	return not (
		_minimap_area(window).encloses(shown) or info.encloses(shown) or commands.encloses(shown)
		or not is_wide(window) and info.merge(commands).encloses(shown))


## Put the panels at the bottom where they belong in a window of this size.
func _arrange() -> void:
	var window := _root.size
	var map_area := _minimap_area(window)
	var map_size := map_area.size.x + BEYOND - MARGIN * 2.0
	_minimap.size = Vector2(map_size, map_size)
	_minimap_panel.screens.assign([Rect2(MARGIN, MARGIN, map_size, map_size)])
	_minimap_panel.offset_top = -map_area.size.y
	_minimap_panel.offset_right = map_area.end.x
	_minimap_panel.queue_redraw()
	_idle_button.offset_top = -map_area.size.y - 44.0
	_idle_button.offset_bottom = -map_area.size.y - 4.0

	# Next to other panels, tuck the ends under them.
	var info := _info_area(window)
	_info_panel.offset_left = info.position.x - 4.0
	_info_panel.offset_right = info.end.x + 4.0
	# In the middle of what is free, or of the window.
	_message_label.offset_left = 0.0 if is_wide(window) else map_area.end.x
	_message_label.offset_right = 0.0 if is_wide(window) else -CARD_WIDTH
	_tooltip.visible = false


## Fill the build menu: a button for each category, and behind it a page with
## the buildings of that category the player can place.
func setup_buttons(types: Array[BuildingData]) -> void:
	for data: BuildingData in types:
		_take_pictures(data)
	for i: int in range(CATEGORIES.size()):
		var category: int = CATEGORIES[i][0]
		var on_page := types.filter(func(data: BuildingData) -> bool: return data.category == category)
		_category_types[category] = on_page
		var button := _add_command(i, UiArt.icon(CATEGORIES[i][1]), CATEGORIES[i][4])
		button.dimmed = on_page.is_empty()
		button.pressed.connect(press_build_slot.bind(i))
		var help: String = CATEGORIES[i][3] + (" None available yet." if on_page.is_empty() else "")
		_attach_tooltip(button, "%s buildings" % CATEGORIES[i][2], "[%s]" % CATEGORIES[i][4], func() -> String:
			return help)
		_category_buttons[category] = button
		var is_any_drawn := on_page.any(func(data: BuildingData) -> bool: return data.is_drawn)
		if on_page.size() > (BUILD_SLOTS - WALL_TOOLS.size() - 1 if is_any_drawn else PAGE_SLOTS):
			push_warning("hud.gd: too many %s buildings for one page" % CATEGORIES[i][2])
		for slot: int in range(on_page.size()):
			_add_build_button(slot, on_page[slot])
	_add_wall_tool_buttons()
	_add_action_buttons()
	_add_order_buttons()
	_refresh_affordability()
	_refresh_commands()


## Use pictures of the models as icons, for a building and what it trains.
func _take_pictures(data: BuildingData) -> void:
	_icon_studio.add(data)
	var training := TrainAbility.of(data)
	if training != null:
		for unit: UnitData in training.units:
			_icon_studio.add(unit)


func _add_build_button(slot: int, data: BuildingData) -> void:
	var button := _add_command(slot, UiArt.icon(data.id, data.color), data.hotkey)
	button.pressed.connect(func() -> void: build_requested.emit(data))
	_attach_tooltip(button, "Build %s" % data.display_name, "[%s]" % data.hotkey, func() -> String:
		return _problem_text(data) + data.description, func() -> Price: return Price.of(data))
	button.price = Price.of(data)
	_build_buttons[data] = button


func _add_wall_tool_buttons() -> void:
	for i: int in range(WALL_TOOLS.size()):
		var entry := WALL_TOOLS[i]
		var button := _add_command(BUILD_SLOTS - WALL_TOOLS.size() + i, UiArt.icon(entry[1]), entry[2])
		button.pressed.connect(func() -> void: wall_tool_requested.emit(entry[0]))
		_attach_tooltip(button, entry[3], "[%s]" % entry[2], func() -> String: return entry[4])
		_wall_tool_buttons[entry[0]] = button


	_from_edge_button = _add_command(BUILD_SLOTS - WALL_TOOLS.size() - 1, null, FROM_EDGE_KEY)
	_from_edge_button.pressed.connect(func() -> void: from_edge_requested.emit())
	_attach_tooltip_from(_from_edge_button, func() -> PackedStringArray:
		return PackedStringArray([
			"First click: %s" % ("the edge" if _placer.from_edge else "the center"),
			"[%s]" % FROM_EDGE_KEY,
			"Circles begin with a click on the %s, and the second click sets the %s. Press to swap the two." % (
				["edge", "center"] if _placer.from_edge else ["center", "edge"]),
		]))


## What to do with the shape that is picked, in a few words.
func wall_hint() -> String:
	var is_edge := _placer.from_edge
	match _placer.tool:
		BuildingPlacer.Tool.CIRCLE:
			return "Click the edge, then the center. Q: center first." if is_edge \
				else "Click the center, then the edge. Q: edge first."
		BuildingPlacer.Tool.PART_CIRCLE:
			return "Click the start, center and end. Q: center first." if is_edge \
				else "Click the center, start and end. Q: edge first."
	return "Drag a line at any angle. Shift turns a corner."


## True while there is a circle to begin at the edge or the center.
func is_from_edge_open() -> bool:
	return are_wall_tools_open() and _placer.tool != BuildingPlacer.Tool.LINE


## True while the shapes to draw walls in can be picked.
func are_wall_tools_open() -> bool:
	var placing := _placer.get_active_data()
	return placing != null and placing.is_drawn and placing.category == _open_category


func _add_action_buttons() -> void:
	for slot: int in range(BUILD_SLOTS):
		var button := _add_command(slot, null, "")
		button.pressed.connect(func() -> void: press_build_slot(slot))
		_attach_tooltip_from(button, func() -> PackedStringArray:
			var actions := open_actions()
			return _explain(actions[slot]) if slot < actions.size() else PackedStringArray(["", "", ""]),
			func() -> Price:
				var actions := open_actions()
				return _price_of(actions[slot]) if slot < actions.size() else null)
		_action_buttons.append(button)


## What an action asks for now, or null if nothing.
func _price_of(action: EntityData) -> Price:
	if action is BuildingData:
		if _is_all_upgrading():
			return null
		var price := Price.of(action)
		price.time = (action as BuildingData).build_time
		return price
	if action is ImprovementData:
		var what := action as ImprovementData
		var level := _level_of(what)
		if _is_active(what) or level == what.steps.size():
			return null
		return Price.create(what.steps[level].cost, what.steps[level].time)
	if action is TechData and (_is_researched_here(action) or Progress.knows(action.id)):
		return null
	if action is ShipmentData:
		var ability := OrbitAbility.of(_selection.building.get_meta("building_data"))
		return Price.create(Orbit.cost_of(ability, action), ability.interval)
	if action is CommandData:
		if (action as CommandData).kind != CommandData.Kind.REPAIR:
			return null
		var cost: Dictionary = {}
		for building: Node3D in _selection.buildings:
			if _repairs.is_damaged(building):
				cost = Economy.sum(cost, _repairs.cost_left(building))
		return Price.create(cost)
	return Price.of(action)


## The title, keys and text of the tooltip of an action.
func _explain(action: EntityData) -> PackedStringArray:
	var title := action.display_name
	var text := _problem_text(action) + action.description
	if action is UnitData:
		var unit := action as UnitData
		title = "Train %s" % title
		var block := BlockAbility.of(unit)
		if block != null and block.is_on_order:
			text += " In a shield wall (W) it closes %d cell, and holds %d locals at a time." % [
				block.cell_count(), block.holds]
		elif block != null:
			text += " Mobile obstacle: closes up to %d cells, and holds %d locals at a time." % [
				block.cell_count(), block.holds]
	elif action is BuildingData:
		var next := action as BuildingData
		if _is_all_upgrading():
			title = "Stop upgrading"
			text = "Stop the upgrade and get its full cost back."
		else:
			title = "Upgrade: %s" % title
			text = "%s%s. %s" % [
				_problem_text(next), _capital(_describe_level(next)),
				next.description if next.icon != "" else ""
			]
	elif action is ImprovementData:
		var what := action as ImprovementData
		var level := _level_of(what)
		if _is_active(what):
			title = "Stop: %s" % what.display_name
			text = "Stop this and get its full cost back."
		elif level == what.steps.size():
			title = "Upgrade: %s" % what.level_name(level)
			text = "%s. This is as good as it gets." % _capital(what.steps[level - 1].describe())
		else:
			var step := what.steps[level]
			var problem := step.problem()
			var count := _improvements.next_in(_selection.leading_buildings(), what).size()
			title = "Upgrade: %s" % what.level_name(level + 1)
			text = "%s%s%s%s. %s" % [
				problem + " " if problem != "" else "",
				"This is for each of %d. " % count if count > 1 else "",
				_capital(step.describe()),
				" in all, up from %s" % what.steps[level - 1].describe() if level > 0 else "",
				what.description
			]
	elif action is TechData:
		var tech := action as TechData
		var effect := StatBonus.describe_all(tech.bonuses)
		if tech is UnitUpgradeData:
			title = "Upgrade: %s" % title
			effect = (tech as UnitUpgradeData).effect_text()
		if _is_researched_here(tech):
			text = "Stop this and get its full cost back."
		else:
			var problem := _research.problem(tech)
			text = "%s%s%s" % [
				problem + " " if problem != "" else "", tech.description,
				" %s." % effect if effect != "" else "",
			]
	elif action is ShipmentData:
		var shipment := action as ShipmentData
		text = "In orbit: %d." % _orbit.amount(shipment.resource)
	elif action is CommandData and (action as CommandData).kind == CommandData.Kind.REPAIR:
		text = "%s%s" % [
			"" if _selection.buildings.any(_repairs.is_damaged) else "Nothing is damaged. ",
			action.description
		]
	elif action is CommandData and (action as CommandData).kind == CommandData.Kind.AIM:
		text = "Now: the %s one. %s" % [
			TowerSystem.AIM_NAMES[_tower_system.aim_of(_selection.building)], action.description
		]
	elif action == BuildingActions.RAISE and _lowering.rest_left() > 0.0:
		text += " They need %d more seconds." % ceili(_lowering.rest_left())
	return PackedStringArray([title, "[%s]" % key_of(action), text])


## The level that the next click on an improvement starts from: that of the selected buildings
## furthest behind.
func _level_of(what: ImprovementData) -> int:
	var waiting := _improvements.next_in(_selection.leading_buildings(), what)
	return Improvements.level_of(
		waiting[0] if not waiting.is_empty() else _selection.building, what)


func _capital(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)


## What stands in the way of something, as a sentence before the rest, or "".
func _problem_text(data: EntityData) -> String:
	var problem := Progress.problem(data)
	return problem + " " if problem != "" else ""


## Buttons for the orders of units, shown while any are selected.
func _add_order_buttons() -> void:
	for slot: int in range(UNIT_ORDERS.size()):
		var order: Array = UNIT_ORDERS[slot]
		var button := _add_command(slot if slot < BUILD_MENU_SLOT else slot + 1, UiArt.icon(order[1]), order[2])
		button.pressed.connect(func() -> void: order_requested.emit(order[0]))
		_attach_tooltip(button, order[3], "[%s]" % order[2], func() -> String:
			return order[4])
		_order_buttons[order[0]] = button
	_build_menu_button = _add_command(BUILD_MENU_SLOT, UiArt.icon("build"), BUILD_KEY)
	_build_menu_button.pressed.connect(open_build_menu)
	_attach_tooltip(_build_menu_button, "Build", "[%s]" % BUILD_KEY, func() -> String:
		return "Choose a building to place.")


## True while the command buttons are the orders of the selected units.
func are_orders_open() -> bool:
	return (
		_selection != null and _selection.own_unit != null and not _build_menu_of_units
		and not is_category_open() and not _placer.is_placing()
	)


## True while the selected units' build menu is open.
func is_build_menu_of_units() -> bool:
	return _build_menu_of_units and _selection.own_unit != null


## Any worker among the selected units brings the build menu along.
func _can_units_build() -> bool:
	return _selection.own_units.any(
		func(unit: PlayerUnit) -> bool: return BuildAbility.of(unit.data) != null)


## Show the build menu in place of the selected units' orders, if any of them can build.
func open_build_menu() -> void:
	if not _can_units_build():
		return
	_build_menu_of_units = true
	_refresh_commands()


## True while the command buttons are the build menu, or a building from it is being placed.
func is_build_menu_open() -> bool:
	return not is_building_selected() and not are_orders_open()


## Go back to the actions of what is selected.
func close_build_menu() -> void:
	_build_menu_of_units = false
	close_category()


## What a level of a building offers, in short.
func _describe_level(data: BuildingData) -> String:
	var parts := PackedStringArray()
	var attack := AttackAbility.of(data)
	if attack != null:
		parts.append("damage %s" % _number(attack.damage))
		parts.append("range %s" % _number(attack.reach))
		parts.append("fires every %ss" % _number(attack.interval))
	var income := IncomeAbility.of(data)
	if income != null:
		parts.append("+%s every %ss" % [Economy.describe(income.amounts), _number(income.interval)])
	var supplies := SuppliesAbility.of(data)
	if supplies != null:
		parts.append("%d supplies" % supplies.amount)
	parts.append("%s health" % _number(data.max_health))
	return ", ".join(parts)


## True while a building is selected, finished or not. The command buttons then
## belong to it, and nothing new can be built until it is let go of.
func is_building_selected() -> bool:
	return _selection != null and _selection.building != null


## True if every selected building is being upgraded.
func _is_all_upgrading() -> bool:
	return _selection.leading_buildings().all(_upgrades.is_upgrading)


## The type and level of the buildings that lead the selection, or null if those are not
## finished.
func selected_actor() -> BuildingData:
	if not is_building_selected() or BuildGrid.is_site(_selection.building):
		return null
	return _selection.building.get_meta("building_data")


## The actions on the open page, in button order.
func open_actions() -> Array[EntityData]:
	if not are_actions_open():
		return []
	var actor := selected_actor()
	if actor == null:
		return BuildingActions.common()
	if _pages_of != actor:
		_pages.clear()
		_pages_of = actor
	return BuildingActions.of(actor) if _pages.is_empty() else _pages.back().entries


## True while the command buttons are the actions of the selected buildings.
func are_actions_open() -> bool:
	return (
		is_building_selected() and not is_category_open() and not _placer.is_placing()
		and not _selection.buildings.all(BuildGrid.is_site)
	)


## The letter of an action.
func key_of(action: EntityData) -> String:
	if action is BuildingData and action.hotkey == "":
		return UPGRADE_KEY
	return action.hotkey


## Ask for one of the selected buildings' actions, or open its page.
func press_action(action: EntityData) -> void:
	if action is ActionPage:
		_pages.append(action)
		_refresh_commands()
	else:
		action_requested.emit(action)


## True while a page of actions is open that leads back to another.
func is_page_open() -> bool:
	return are_actions_open() and not _pages.is_empty()


## True while the command buttons are a menu that was opened from another.
func is_menu_open() -> bool:
	return (
		is_page_open() or is_category_open()
		# The orders of the units can't show while something is placed.
		or is_build_menu_of_units() and not _placer.is_placing())


## Go back to the menu that this one was opened from.
func close_menu() -> void:
	if is_page_open():
		close_page()
	elif is_category_open():
		close_category()
	else:
		close_build_menu()


## True if there is a selection to let go of that nothing is being done with.
func can_let_go() -> bool:
	return (
		not _selection.all().is_empty() and not _placer.is_placing() and not _unit_orders.is_aiming())


## True if a building that leads the selection is making something that can be called off.
func _is_making() -> bool:
	return _selection.leading_buildings().any(func(building: Node3D) -> bool:
		return (
			not _training.queue_of(building).is_empty() or _upgrades.is_upgrading(building)
			or not _improvements.jobs_of(building).is_empty() or _research.is_busy(building)))


func close_page() -> void:
	_pages.pop_back()
	_refresh_commands()


func _is_researched_here(tech: TechData) -> bool:
	return _selection.leading_buildings().any(
		func(building: Node3D) -> bool: return _research.tech_of(building) == tech)


## Do what the command button in a slot does, if there is one.
func press_build_slot(slot: int) -> void:
	if are_actions_open():
		var actions := open_actions()
		if slot < actions.size():
			press_action(actions[slot])
	elif is_building_selected():
		return
	elif is_category_open():
		var on_page: Array = _category_types[_open_category]
		if slot < on_page.size():
			build_requested.emit(on_page[slot])
	elif slot < CATEGORIES.size():
		var category: int = CATEGORIES[slot][0]
		if _category_types[category].is_empty():
			show_message("There are no %s buildings yet." % CATEGORIES[slot][2])
		else:
			open_category(category)


func open_category(category: int) -> void:
	_open_category = category
	_refresh_commands()


## Go back to the list of categories.
func close_category() -> void:
	open_category(NO_CATEGORY)


func is_category_open() -> bool:
	return _open_category != NO_CATEGORY


## Connect the interface to the running game. Call once everything exists.
func setup(
		camera_rig: CameraRig,
		placer: BuildingPlacer,
		selection: Selection,
		horde_manager: HordeManager,
		unit_manager: UnitManager,
		training: Training,
		construction: Construction,
		forestry: Forestry,
		gathering: Gathering,
		upgrades: Upgrades,
		improvements: Improvements,
		unit_orders: UnitOrders,
		town_hall: Node3D) -> void:
	_camera_rig = camera_rig
	_placer = placer
	_selection = selection
	_horde_manager = horde_manager
	_unit_manager = unit_manager
	_training = training
	_construction = construction
	_forestry = forestry
	_gathering = gathering
	_upgrades = upgrades
	_improvements = improvements
	_unit_orders = unit_orders
	_wave_spawner = horde_manager.get_wave_spawner()
	if _wave_spawner.can_call:
		_add_call_button()
	_town_hall = town_hall
	_take_pictures(town_hall.get_meta("building_data"))
	_horde_manager.unit_killed.connect(func() -> void: _kill_count += 1)
	_unit_manager.unit_lost.connect(_on_unit_lost)
	_minimap.camera = camera_rig.get_camera()
	_minimap.buildings_parent = placer.buildings_parent
	_minimap.follow_placing(placer)
	_minimap.horde_manager = horde_manager
	_minimap.unit_manager = unit_manager
	_minimap.is_order_waiting = _unit_orders.is_aiming


## Connect what depends on the mission and on what the player has unlocked. Call right after
## setup. mission is null if there is nothing to win.
func setup_progress(
		repairs: Repairs,
		elevators: Elevators,
		lowering: Lowering,
		research: Research,
		government: Government,
		orbit: Orbit,
		tower_system: TowerSystem,
		mission: Mission) -> void:
	_repairs = repairs
	_elevators = elevators
	_lowering = lowering
	_research = research
	_government = government
	_orbit = orbit
	_tower_system = tower_system
	_mission = mission
	_tracker.visible = mission != null


## Connect what depends on what the player sees. Call right after setup as well.
func setup_vision(vision: Vision, route_preview: RoutePreview) -> void:
	_minimap.vision = vision
	_route_preview = route_preview


## Connect who is on fire. Call right after setup as well.
func setup_fire(burning: BurningBodies) -> void:
	_burning = burning


## Draw attention to a spot on the minimap.
func ping(at: Vector3) -> void:
	_minimap.ping(at)
	_alerts.push_front(at)
	if _alerts.size() > MAX_ALERTS:
		_alerts.pop_back()


## Where something last happened, or if it was asked for just before, the time before that.
## Null if nothing has.
func next_alert() -> Variant:
	if _alerts.is_empty():
		return null
	var now := Time.get_ticks_msec()
	_alert_at = (_alert_at + 1) % _alerts.size() if now - _alert_seen_at < ALERT_STEP_TIME else 0
	_alert_seen_at = now
	return _alerts[_alert_at]


## Hide what the mission asks for, or show it again.
func toggle_tracker() -> void:
	_is_tracker_hidden = not _is_tracker_hidden
	_tracker.visible = _mission != null and not _is_tracker_hidden


## Point at what comes next for the task: the button itself, the one that leads there, or the
## building that has it.
func _refresh_task() -> void:
	var shown := null if _is_tracker_hidden else task
	var what: EntityData = null if shown == null or shown.is_done else shown.points_to
	var button: Control = null
	var spot: Node3D = null
	var hint := ""
	if what is BuildingData and _placer.get_active_data() == null:
		button = _way_to_building(what)
		if button == null and is_building_selected():
			hint = "Click empty ground first."
	elif what is UnitData:
		button = _way_to_action(what)
		if button == null and not _placer.is_placing():
			spot = _trainer_of(what)
	elif what is TechData:
		button = _way_to_action(what)
		if button == null and not _placer.is_placing():
			spot = _first_that(func(data: BuildingData) -> bool: return _researches(data, what))
	_arrow.camera = _camera_rig.get_camera()
	_arrow.placer = _placer
	_arrow.point_at(button, spot)
	_task_overlay.show_task(shown, hint)


## The button to press next to place a building, or null.
func _way_to_building(data: BuildingData) -> ConsoleButton:
	if is_category_open():
		return _build_buttons.get(data) if _open_category == data.category else _back_button
	for button: ConsoleButton in [_category_buttons.get(data.category), _build_menu_button]:
		if button != null and button.visible:
			return button
	return null


## The button to press next for something that the selected building can do, or null.
func _way_to_action(what: EntityData) -> ConsoleButton:
	var actions := open_actions()
	for slot: int in range(mini(actions.size(), _action_buttons.size())):
		var page := actions[slot] as ActionPage
		if actions[slot] == what or page != null and page.entries.has(what):
			return _action_buttons[slot]
	return null


## A building that trains a unit, unless one is selected, or null.
func _trainer_of(unit: UnitData) -> Node3D:
	return _first_that(func(data: BuildingData) -> bool:
		var training := TrainAbility.of(data)
		return training != null and unit in training.units)


func _researches(data: BuildingData, tech: TechData) -> bool:
	var ability := ResearchAbility.of(data)
	return ability != null and ability.tree != null and tech in ability.tree.techs


## A finished building whose data passes a test, or null.
func _first_that(fits: Callable) -> Node3D:
	for building: Node3D in BuildGrid.standing_buildings():
		if not BuildGrid.is_site(building) and fits.call(building.get_meta("building_data")):
			return building
	return null


## Add a panel of a special mode, below the tooltips.
func add_panel(panel: Control) -> void:
	_root.add_child(panel)
	_root.move_child(_tooltip, -1)


## Show a message above the console. Sticky messages stay until replaced.
func show_message(text: String, color: Color = UiArt.GOLD, sticky: bool = false) -> void:
	_message_label.text = text
	_message_label.add_theme_color_override("font_color", color)
	_message_label.modulate.a = 1.0
	_message_left = INF if sticky else MESSAGE_TIME


## Tell about something the first time it comes up in a run. F1 then opens its article in
## the Handbook.
func suggest(title: String, text: String, color: Color = UiArt.GOLD) -> void:
	if _suggested.has(title):
		return
	_suggested[title] = true
	_suggestion = title
	_suggestion_left = SUGGESTION_TIME
	show_message("%s [F1] tells you more." % text, color)


## The title of the article that fits what the player looks at: the button under the cursor,
## what a message has just told about, what is being placed, or the selection.
func handbook_topic() -> String:
	var texts := PackedStringArray()
	if _tooltip.visible:
		texts.append(_tooltip_title.text)
	if _suggestion_left > 0.0:
		texts.append(_suggestion)
	if _placer.get_active_data() != null:
		texts.append(_placer.get_active_data().display_name)
	elif _name_label.visible:
		texts.append(_name_label.text)
	for text: String in texts:
		var title := Handbook.named_in(text)
		if title != "":
			return title
	return Handbook.START


## Flash large words across the view, for what happens once in a run. They let clicks through.
func flash(text: String, color: Color = UiArt.RED) -> void:
	_flash_label.text = text
	_flash_label.add_theme_color_override("font_color", color)
	_flash_label.modulate.a = 0.0
	_flash_label.visible = true
	var fade := _flash_label.create_tween()
	for i: int in range(FLASHES):
		fade.tween_property(_flash_label, "modulate:a", 1.0, FLASH_TIME)
		if i < FLASHES - 1:
			fade.tween_property(_flash_label, "modulate:a", 0.35, FLASH_TIME)
	fade.tween_interval(FLASH_STAYS)
	fade.tween_property(_flash_label, "modulate:a", 0.0, 1.0)
	fade.tween_callback(_flash_label.hide)


func clear_message() -> void:
	_message_left = 0.0


func set_paused(paused: bool) -> void:
	_paused_label.visible = paused
	_pause_button.icon = UiArt.icon("resume" if paused else "pause")
	_pause_button.active = paused


# ---------------------------------------------------------------------------
# Construction
# ---------------------------------------------------------------------------

## Everything there is to know at any time, in one line: what the player has, the next wave and
## the Town Hall, who is there, and the way to the windows.
func _build_top_bar() -> void:
	var bar := FramedPanel.new()
	bar.rivets = false
	bar.anchor_right = 1.0
	# Only the lower edge of its frame shows.
	bar.offset_left = -BEYOND
	bar.offset_right = BEYOND
	bar.offset_top = -BEYOND
	bar.offset_bottom = TOP_HEIGHT
	_root.add_child(bar)
	# What belongs in it goes in here, so that its corner is that of the window.
	var row := Control.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = BEYOND
	row.offset_top = BEYOND + 1.0
	row.offset_right = -BEYOND
	bar.add_child(row)

	var x := 6.0
	for type: String in Economy.NAMES:
		var width := SUPPLIES_WIDTH if type == Economy.SUPPLIES else RESOURCE_WIDTH
		_add_resource(row, type, Rect2(x, 0.0, width, BAR_BUTTON))
		x += width
	_build_wave_clock(row)

	x = -6.0
	x = _add_bar_button(row, "Menu", x, 68.0, open_menu, "Menu", "[Esc]", func() -> String:
		return "Save or load, settings, another map or the way out, and a list of keys.").offset_left
	x = _add_bar_button(row, "?", x - 3.0, 30.0, func() -> void:
		HandbookWindow.open(get_tree(), handbook_topic()), "Handbook", "[F1]", func() -> String:
			return "Explains everything in the game. Press F1 with the cursor on another button to read about that.").offset_left
	# Its lamps are the places for policies, lit for those in force.
	_government_button = _add_bar_button(row, "Policies", x - 3.0, 134.0, func() -> void:
		government_requested.emit(), "Government", "[F2]", _government_text)
	x = _government_button.offset_left - 6.0
	for i: int in range(3):
		_add_count(row, ["Units", "Locals", "Killed"][i], x - COUNT_WIDTH * (3 - i))


## A button at the right end of the top bar. right is where it ends, from that side.
func _add_bar_button(
		row: Control, text: String, right: float, width: float, action: Callable,
		title: String, key: String, help: Callable) -> ConsoleButton:
	var button := ConsoleButton.new()
	button.text = text
	button.anchor_left = 1.0
	button.anchor_right = 1.0
	button.offset_left = right - width
	button.offset_right = right
	button.offset_bottom = BAR_BUTTON
	button.pressed.connect(action)
	_attach_tooltip(button, title, key, help)
	row.add_child(button)
	return button


## A number with what it counts above it.
func _add_count(row: Control, title: String, x: float) -> void:
	var number := UiArt.label("0")
	for label: Label in [UiArt.label(title, UiArt.TEXT_DIM, 1.25), number]:
		label.anchor_left = 1.0
		label.anchor_right = 1.0
		label.offset_left = x
		label.offset_right = x + COUNT_WIDTH - 6.0
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		label.offset_top = 10.0 if label == number else 0.0
		row.add_child(label)
	_count_labels.append(number)


## The pause button, what comes next with the button to call it, and below that the health of the Town Hall.
func _build_wave_clock(row: Control) -> void:
	var clock_area := Control.new()
	clock_area.anchor_left = 0.5
	clock_area.anchor_right = 0.5
	clock_area.offset_left = -144.0
	clock_area.offset_right = 144.0
	clock_area.offset_bottom = BAR_BUTTON
	clock_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(clock_area)
	_pause_button = ConsoleButton.new()
	_pause_button.icon = UiArt.icon("pause")
	_pause_button.has_small_icon = true
	_pause_button.size = Vector2(40.0, BAR_BUTTON)
	_pause_button.pressed.connect(func() -> void: pause_requested.emit())
	_attach_tooltip(_pause_button, "Pause", "[Space]", func() -> String:
		return "Stop time. You can still look around and build.")
	clock_area.add_child(_pause_button)

	var state := Control.new()
	state.position = Vector2(46.0, 0.0)
	state.size = Vector2(242.0, BAR_BUTTON)
	_attach_tooltip_from(state, func() -> PackedStringArray:
		if not is_instance_valid(_town_hall):
			return PackedStringArray(["", "", ""])
		var data: BuildingData = _town_hall.get_meta("building_data")
		return PackedStringArray([data.display_name, "[Backspace]", "The bar is its health: %d of %d." % [
			ceili(BuildGrid.get_health(_town_hall)), ceili(data.max_health)]]))
	clock_area.add_child(state)
	_wave_label = UiArt.label("", UiArt.GOLD)
	_wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wave_label.position.y = 0.0
	_wave_label.size.x = state.size.x
	state.add_child(_wave_label)
	_town_hall_bar = _make_health_bar(func() -> float: return _town_hall_health)
	_town_hall_bar.position = Vector2(0.0, 21.0)
	_town_hall_bar.size = Vector2(state.size.x, 9.0)
	state.add_child(_town_hall_bar)
	_wave_clock = clock_area


## Beside what comes next.
func _add_call_button() -> void:
	_call_button = ConsoleButton.new()
	_call_button.icon = UiArt.icon("call_wave")
	_call_button.has_small_icon = true
	_call_button.position.x = 288.0 + 6.0
	_call_button.size = Vector2(CALL_WIDTH, BAR_BUTTON)
	_call_button.pressed.connect(func() -> void: next_wave_requested.emit())
	_attach_tooltip(_call_button, "Call the next wave", "[F11]", func() -> String:
		var problem := _wave_spawner.call_problem()
		return problem if problem != "" else (
			"It sets out now instead of in %s. It is as large as it would have been." % clock(
				_wave_spawner.time_to_next_wave())))
	_wave_clock.add_child(_call_button)


## Everything that isn't part of playing. Time stands still while it is open.
func open_menu() -> void:
	var menu := GameMenu.new()
	menu.has_lesson = task != null and GameRun.setup.is_lesson
	menu.saves_requested.connect(saves_requested.emit)
	menu.end_lesson_requested.connect(end_lesson_requested.emit)
	menu.restart_requested.connect(restart_requested.emit)
	menu.leave_requested.connect(menu_requested.emit)
	add_child(menu)


## An icon and an amount in the top bar, explained when pointed at.
func _add_resource(row: Control, type: String, place: Rect2) -> void:
	var cell := Control.new()
	cell.position = place.position
	cell.size = place.size
	row.add_child(cell)
	var icon := TextureRect.new()
	icon.texture = UiArt.icon(type)
	icon.texture_filter = UiArt.FILTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.size = UiArt.ICON_SIZE
	icon.position.y = 3.0
	cell.add_child(icon)
	var label := UiArt.label("", UiArt.TEXT)
	label.position = Vector2(30.0, 0.0)
	cell.add_child(label)
	_resource_labels[type] = label
	var drain := UiArt.label("", UiArt.YELLOW, 1.25)
	drain.position = Vector2(30.0, 17.0)
	cell.add_child(drain)
	_drain_labels[type] = drain
	_attach_tooltip(cell, Economy.display_name(type), "", func() -> String:
		var upkeep: int = Economy.upkeep().get(type, 0)
		return RESOURCE_HELP[type] + (
			" Upkeep takes %d a minute.%s" % [
				upkeep, " There is not enough for it, so those who need it hit less hard."
				if Economy.is_unpaid else ""
			] if upkeep > 0 else ""
		))


func _build_minimap_panel() -> void:
	var panel := _add_console_panel(SIDE_HEIGHT)
	_minimap_panel = panel
	panel.offset_left = -BEYOND
	_minimap = Minimap.new()
	_minimap.position = Vector2(MARGIN, MARGIN)
	_minimap.location_picked.connect(func(pos: Vector3) -> void: location_picked.emit(pos))
	_minimap.order_given.connect(
		func(pos: Vector3, is_right: bool) -> void: spot_ordered.emit(pos, is_right))
	panel.add_child(_minimap)

	_idle_button = ConsoleButton.new()
	_idle_button.icon = UiArt.icon("worker")
	_idle_button.size = Vector2(52.0, 40.0)
	_idle_button.anchor_top = 1.0
	_idle_button.anchor_bottom = 1.0
	_idle_button.offset_left = 4.0
	_idle_button.offset_right = 56.0
	_idle_button.visible = false
	_idle_button.pressed.connect(func() -> void: idle_worker_requested.emit())
	_attach_tooltip(_idle_button, "Idle workers", "[F8]", func() -> String:
		return "Select a worker who has nothing to do. Again for the next one.")
	_root.add_child(_idle_button)


func _build_info_panel() -> void:
	var portrait_space := PORTRAIT_SIZE.x + MARGIN
	var panel := _add_console_panel(CONSOLE_HEIGHT)
	_info_panel = panel
	panel.visible = false
	panel.screens = [Rect2(MARGIN, MARGIN, -portrait_space - MARGIN, -MARGIN)]
	_root.move_child(panel, 0)

	var screen := Control.new()
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.clip_contents = true
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.offset_left = MARGIN
	screen.offset_top = MARGIN
	screen.offset_right = -portrait_space - MARGIN
	screen.offset_bottom = -MARGIN
	panel.add_child(screen)

	_name_label = UiArt.label("", UiArt.TEXT, 3)
	_name_label.position = Vector2(12.0, 0.0)
	screen.add_child(_name_label)
	_health_bar = _make_health_bar(func() -> float: return _shown_health)
	_health_bar.position = Vector2(12.0, 34.0)
	_health_bar.size = Vector2(170.0, 14.0)
	screen.add_child(_health_bar)
	_health_label = UiArt.label()
	_health_label.position = Vector2(192.0, 30.0)
	screen.add_child(_health_label)
	_placing_price = PriceRow.new()
	_placing_price.position = Vector2(8.0, 29.0)
	screen.add_child(_placing_price)
	_stats_label = UiArt.label("", UiArt.GOLD)
	_stats_label.add_theme_constant_override("line_spacing", 0)
	_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stats_label.anchor_right = 1.0
	_stats_label.offset_left = 12.0
	_stats_label.offset_right = -6.0
	_stats_label.offset_top = STATS_TOP
	screen.add_child(_stats_label)
	_description_label = UiArt.label("", UiArt.TEXT_DIM, 1.5)
	_description_label.add_theme_constant_override("line_spacing", 0)
	_description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description_label.anchor_right = 1.0
	_description_label.offset_left = 12.0
	_description_label.offset_right = -10.0
	screen.add_child(_description_label)

	_build_queue_row(screen)
	_icons = SelectionIcons.new()
	_icons.position = Vector2(3.0, 32.0)
	_icons.visible = false
	_icons.picked.connect(selection_picked.emit)
	screen.add_child(_icons)
	for cell: SelectionIcons.Cell in _icons.cells:
		_attach_tooltip_from(cell, _explain_icon.bind(cell))
	_stat_tiles = StatTiles.new()
	_stat_tiles.anchor_right = 1.0
	_stat_tiles.offset_left = 4.0
	_stat_tiles.offset_right = -4.0
	_stat_tiles.offset_top = STATS_TOP + 2.0
	_stat_tiles.visible = false
	screen.add_child(_stat_tiles)
	for tile: StatTiles.Tile in _stat_tiles.tiles:
		_attach_tooltip_from(tile, _explain_tile.bind(tile))
	_aim_label = UiArt.label("", UiArt.TEXT_DIM, 1.5)
	_kills_label = UiArt.label("", UiArt.GOLD)
	_path_lamps = Control.new()
	_path_lamps.size = Vector2(36.0, 12.0)
	_path_lamps.position.y = 12.0
	_path_lamps.visible = false
	_path_lamps.draw.connect(_draw_path_lamps)
	screen.add_child(_path_lamps)
	_attach_tooltip_from(_path_lamps, _explain_path)
	for right: Array in [[_kills_label, 6.0], [_aim_label, 33.0]]:
		var label: Label = right[0]
		label.anchor_left = 1.0
		label.anchor_right = 1.0
		label.offset_right = -10.0
		label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		label.offset_top = right[1]
		label.visible = false
		screen.add_child(label)
	_aim_label.anchor_left = 0.0
	_aim_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_aim_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

	_portrait = Portrait.new()
	_portrait.size = PORTRAIT_SIZE
	_portrait.anchor_left = 1.0
	_portrait.anchor_right = 1.0
	_portrait.offset_left = -portrait_space
	_portrait.offset_right = -MARGIN
	_portrait.offset_top = MARGIN
	_portrait.offset_bottom = MARGIN + PORTRAIT_SIZE.y
	panel.add_child(_portrait)
	_portrait.mouse_filter = Control.MOUSE_FILTER_PASS
	_attach_tooltip_from(_portrait, _explain_portrait)


## The units a building is training, and how far along the first one is.
func _build_queue_row(screen: Control) -> void:
	_queue_row = Control.new()
	_queue_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_queue_row.position = Vector2(6.0, 77.0)
	screen.add_child(_queue_row)
	_training_bar = Control.new()
	_training_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_training_bar.draw.connect(func() -> void:
		UiArt.draw_bar(_training_bar, Rect2(Vector2.ZERO, _training_bar.size), _training_done, UiArt.GOLD))
	_training_bar.position = Vector2(0.0, QUEUE_BUTTON_SIZE.y + 3.0)
	_training_bar.size = Vector2(170.0, 11.0)
	_queue_row.add_child(_training_bar)


func _add_queue_button() -> void:
	var button := ConsoleButton.new()
	var number := _queue_buttons.size()
	button.size = QUEUE_BUTTON_SIZE
	button.position.x = number * (QUEUE_BUTTON_SIZE.x + QUEUE_GAP)
	button.pressed.connect(func() -> void: cancel_training_requested.emit(number))
	_attach_tooltip(button, "Stop training", "", func() -> String:
		return "Take this unit out of the queue and get its full cost back.")
	_queue_row.add_child(button)
	_queue_buttons.append(button)


func _build_command_panel() -> void:
	var panel := _add_console_panel(CONSOLE_HEIGHT)
	_command_panel = panel
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -CARD_WIDTH
	panel.offset_right = BEYOND
	panel.screens = [Rect2(MARGIN, MARGIN, -MARGIN, -MARGIN)]
	panel.name = "Commands"

	_demolish_button = _add_command(DEMOLISH_SLOT, UiArt.icon("demolish"), DEMOLISH_KEY)
	_demolish_button.pressed.connect(press_demolish)
	_attach_tooltip(_demolish_button, "Demolish", "[%s]" % DEMOLISH_KEY, func() -> String:
		return "Remove what is selected and get its full cost back. Click or press the key twice.")
	_cancel_button = _add_command(CANCEL_SLOT, UiArt.icon("cancel"), "")
	_cancel_button.pressed.connect(func() -> void: cancel_requested.emit())
	_attach_tooltip_from(_cancel_button, func() -> PackedStringArray:
		if _placer.is_placing() or _unit_orders.is_aiming():
			return PackedStringArray(["Cancel", "[Esc]", "Stop placing or giving an order."])
		return PackedStringArray([
			"Cancel", "", "Take back the last thing this building is making, and get its full cost back."]))
	_back_button = ConsoleButton.new()
	_back_button.icon = UiArt.icon("back")
	_back_button.has_small_icon = true
	_back_button.position = Vector2(MARGIN, MARGIN)
	_back_button.size = BACK_SIZE
	panel.add_child(_back_button)
	_back_button.pressed.connect(func() -> void: back_requested.emit())
	_attach_tooltip(_back_button, "Back", "[Esc]", func() -> String:
		return "Go to the previous menu, or let go of the selection. What is going on goes on.")


func _build_messages() -> void:
	_paused_label = UiArt.label("PAUSED", UiArt.GOLD, 3)
	_paused_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_paused_label.anchor_right = 1.0
	_paused_label.offset_top = TOP_HEIGHT + 4.0
	_paused_label.visible = false
	_root.add_child(_paused_label)

	_flash_label = UiArt.label("", UiArt.RED, 4.0)
	_flash_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_flash_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_flash_label.anchor_right = 1.0
	_flash_label.offset_left = TRACKER_WIDTH + MARGIN   # as much on both sides
	_flash_label.offset_right = -TRACKER_WIDTH - MARGIN
	_flash_label.anchor_top = 0.22
	_flash_label.anchor_bottom = 0.22
	_flash_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_label.visible = false
	_root.add_child(_flash_label)

	_message_label = UiArt.label("", UiArt.GOLD)
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message_label.anchor_right = 1.0
	_message_label.anchor_top = 1.0
	_message_label.anchor_bottom = 1.0
	_message_label.offset_top = -CONSOLE_HEIGHT - 32.0
	_message_label.offset_bottom = -CONSOLE_HEIGHT - 8.0
	_root.add_child(_message_label)


## What the player is here for, and what comes next.
func _build_tracker() -> void:
	_tracker = FramedPanel.new()
	_tracker.is_slip = true
	_tracker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tracker.anchor_left = 1.0
	_tracker.anchor_right = 1.0
	_tracker.offset_left = -TRACKER_WIDTH - 6.0
	_tracker.offset_right = -6.0
	_tracker.offset_top = TOP_HEIGHT + 6.0
	_tracker.visible = false
	_root.add_child(_tracker)
	_tracker_title = UiArt.label("", UiArt.GOLD)
	_tracker_label = UiArt.label("", UiArt.TEXT, 1.5)
	for label: Label in [_tracker_title, _tracker_label]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.position = Vector2(10.0, 6.0)
		label.size.x = TRACKER_WIDTH - 20.0
		_tracker.add_child(label)


## Who talks to the player at the top left, and what they are to do.
func _build_task() -> void:
	comms = CommsPanel.new()
	comms.position = Vector2(6.0, TOP_HEIGHT + 6.0)
	_root.add_child(comms)
	_task_overlay = TaskOverlay.new()
	_task_overlay.offset_top = TOP_HEIGHT + 42.0   # below the word that time stands still
	_task_overlay.visible = false
	_root.add_child(_task_overlay)
	_task_list = TaskList.new()
	_task_list.position.x = 10.0
	_task_list.size.x = TRACKER_WIDTH - 20.0
	_tracker.add_child(_task_list)
	_arrow = PointerArrow.new()
	_arrow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_arrow)


func _refresh_tracker() -> void:
	if _mission == null:
		return
	var title := "%s: %s" % [GameRun.setup.title, _mission.data.display_name]
	if _tracker_title.text != title:
		_tracker_title.text = title
	var lines := _mission.status()
	if _wave_spawner.waits_for_contact:
		lines.append("No locals come until you find a settlement.")
		if _wave_spawner.plan.grows_with_wait():
			lines.append("The longer that takes, the stronger all waves.")
	elif not _wave_spawner.is_done():
		var warning := _wave_spawner.time_to_warning()
		if warning >= 0.0:
			lines.append("The others are warned in %s." % clock(warning))
		lines.append("%s: %s" % [
			"Now" if _wave_spawner.is_spawning() else "Next",
			_wave_spawner.current_wave().describe()
		])
	if _route_preview.has_hidden_part():
		lines.append("Some of them come from a settlement you haven't found.")
	var text := "\n".join(lines)
	if _tracker_label.text != text:
		_tracker_label.text = text
		_tracker_label.size.y = 0.0
	_task_list.position.y = _tracker_title.position.y + _tracker_title.get_minimum_size().y + 2.0
	_task_list.show_task(task)
	_tracker_label.position.y = _task_list.position.y + _task_list.size.y
	_tracker.offset_bottom = (
		_tracker.offset_top + _tracker_label.position.y + _tracker_label.get_minimum_size().y + 8.0)


func _government_text() -> String:
	var lines := PackedStringArray()
	for policy: DecreeData in _government.policies():
		lines.append("%s: %s." % [policy.display_name, policy.effect_text(_government.step_of(policy))])
	return "\n".join(lines) if not lines.is_empty() else "No policy is in force."


func _build_tooltip() -> void:
	_tooltip = FramedPanel.new()
	_tooltip.is_slip = true
	_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip.size = Vector2(TOOLTIP_WIDTH, 100.0)
	_tooltip.visible = false
	_root.add_child(_tooltip)

	_tooltip_title = UiArt.label()
	_tooltip_title.position = Vector2(TOOLTIP_EDGE, 8.0)
	_tooltip.add_child(_tooltip_title)
	_tooltip_key = UiArt.label("", UiArt.GOLD)
	_tooltip_key.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_tooltip_key.anchor_right = 1.0
	_tooltip_key.offset_right = -TOOLTIP_EDGE
	_tooltip_key.offset_top = 8.0
	_tooltip.add_child(_tooltip_key)
	_tooltip_price = PriceRow.new()
	_tooltip_price.position = Vector2(TOOLTIP_EDGE, 34.0)
	_tooltip.add_child(_tooltip_price)
	_tooltip_body = UiArt.label("", UiArt.TEXT_DIM)
	_tooltip_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tooltip_body.position = Vector2(TOOLTIP_EDGE, 32.0)
	_tooltip_body.size.x = TOOLTIP_WIDTH - TOOLTIP_EDGE * 2.0
	_tooltip.add_child(_tooltip_body)


## A plate standing on the bottom edge of the window.
func _add_console_panel(height: float) -> FramedPanel:
	var panel := FramedPanel.new()
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_top = -height
	panel.offset_bottom = BEYOND
	_root.add_child(panel)
	return panel


## Put a button in one of the command slots, counted from the top left, with the column at the
## right last.
func _add_command(slot: int, icon: Texture2D, hotkey: String) -> ConsoleButton:
	var button := ConsoleButton.new()
	button.icon = icon
	button.hotkey = hotkey
	button.size = BUTTON_SIZE
	var at := (
		Vector2(slot % COLUMNS, slot / COLUMNS) if slot < BUILD_SLOTS
		else Vector2(COLUMNS, slot - BUILD_SLOTS))
	button.position = Vector2(MARGIN + BACK_SIZE.x + SIDE_GAP, MARGIN) + at * (BUTTON_SIZE + Vector2.ONE * BUTTON_GAP)
	if slot >= BUILD_SLOTS:
		button.position.x += SIDE_GAP - BUTTON_GAP
	_root.get_node("Commands").add_child(button)
	return button


## Explain a control while the cursor is on it: below the top bar for anything
## in it, and above the command buttons for the rest. price returns a Price, or null.
func _attach_tooltip(
	control: Control, title: String, key: String, body: Callable, price: Callable = Callable()
) -> void:
	_attach_tooltip_from(control, func() -> PackedStringArray:
		return PackedStringArray([title, key, body.call()]), price)


## The same with a function that returns the title, the keys and the text.
func _attach_tooltip_from(control: Control, explain: Callable, price: Callable = Callable()) -> void:
	control.mouse_entered.connect(func() -> void:
		_tooltip_owner = control
		_show_tooltip(explain.call(), price.call() if price.is_valid() else null))
	control.mouse_exited.connect(func() -> void:
		if _tooltip_owner == control:
			_tooltip.visible = false)


## The tooltip is as high as what it says.
func _show_tooltip(parts: PackedStringArray, price: Price) -> void:
	if parts[0] == "":
		_tooltip.visible = false
		return
	_tooltip_title.text = parts[0]
	_tooltip_key.text = parts[1]
	_tooltip_body.text = parts[2]
	_pointed_price = price
	_refresh_left = 0.0
	_tooltip_price.show_price(price)
	var y := 32.0
	if _tooltip_price.visible:
		y += _tooltip_price.size.y + 6.0
	_tooltip_body.position.y = y
	_tooltip_body.size.y = 0.0
	_tooltip.size.y = y + _tooltip_body.get_minimum_size().y + 10.0
	_tooltip.queue_redraw()
	if _tooltip_owner.global_position.y < TOP_HEIGHT:
		_tooltip.position = Vector2(
			minf(_tooltip_owner.global_position.x, _root.size.x - TOOLTIP_WIDTH - 4.0), TOP_HEIGHT + 4.0)
	else:
		_tooltip.position = _root.size - _tooltip.size - Vector2(4.0, CONSOLE_HEIGHT + 4.0)
	_tooltip.visible = true


func _make_health_bar(fraction: Callable) -> Control:
	var bar := Control.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.draw.connect(func() -> void:
		UiArt.draw_health(bar, Rect2(Vector2.ZERO, bar.size), fraction.call()))
	return bar


# ---------------------------------------------------------------------------
# Updates
# ---------------------------------------------------------------------------

## The button or its key must be pressed twice, because it sits right below the upgrades and
## among the letters of other commands.
func press_demolish() -> void:
	if _is_demolish_armed():
		_demolish_left = 0.0
		demolish_requested.emit()
		return
	_to_demolish = _selection.buildings.duplicate()
	_demolish_left = DEMOLISH_CONFIRM_TIME
	var what := "%d buildings" % _to_demolish.size()
	if _to_demolish.size() == 1:
		what = "the %s" % (_to_demolish[0].get_meta("building_data") as BuildingData).display_name
	show_message("Click or press [X] again to demolish %s." % what, UiArt.RED)


## True while the next click on Demolish removes what is selected.
func _is_demolish_armed() -> bool:
	return _demolish_left > 0.0 and _to_demolish == _selection.buildings


func _process(delta: float) -> void:
	_demolish_left -= delta
	_attack_warning_left -= delta
	_message_left -= delta
	_suggestion_left -= delta
	if _message_left < 1.0:
		_message_label.modulate.a = maxf(_message_left, 0.0)
	_refresh_left -= delta
	if _refresh_left <= 0.0:
		refresh()


# What the player does shows at once.
func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouseButton:
		_refresh_left = 0.0


## Bring everything shown up to date with the game.
func refresh() -> void:
	_refresh_left = REFRESH_INTERVAL
	if _selection == null:
		return

	var window_height := _root.size.y
	_minimap.view_top = TOP_HEIGHT / window_height
	_minimap.view_bottom = 1.0 - CONSOLE_HEIGHT / window_height

	var counts: Array[int] = [
		_unit_manager.units.size(), _horde_manager.raider_count(), _kill_count]
	for i: int in range(counts.size()):
		_count_labels[i].text = str(counts[i])
	_wave_label.text = _wave_text()
	if _call_button != null:
		_call_button.dimmed = _wave_spawner.call_problem() != ""
	_town_hall_health = 0.0
	if is_instance_valid(_town_hall):
		_town_hall_health = (
			maxf(BuildGrid.get_health(_town_hall), 0.0)
			/ (_town_hall.get_meta("building_data") as BuildingData).max_health
		)
	_town_hall_bar.queue_redraw()

	_refresh_info()
	_refresh_commands()
	_refresh_task()
	_refresh_drains()
	_refresh_tracker()
	_suggest_news()
	_idle_button.visible = not _construction.idle_workers().is_empty()
	_government_button.visible = is_instance_valid(_town_hall)
	if _government_button.visible:
		_government_button.show_level(
			_government.policies().size(),
			GovernAbility.of(_town_hall.get_meta("building_data")).policy_slots
		)


## What the thing under the cursor or about to be placed would take, below what there is of it.
## Otherwise what upkeep takes.
func _refresh_drains() -> void:
	var price := _pointed_price if _tooltip.visible else null
	var cost: Dictionary = price.cost if price != null else {}
	if price == null and _placer.get_active_data() != null:
		cost = _placer.plan_cost()
	var upkeep := Economy.upkeep()
	for type: String in _drain_labels:
		var text := ""
		var color := UiArt.YELLOW
		if cost.get(type, 0) > 0:
			text = "-%d" % cost[type]
			color = UiArt.TEXT if Economy.can_afford({type: cost[type]}) else UiArt.RED
		elif type == Economy.SUPPLIES and price != null and price.population > 0:
			text = "+%d" % price.population
			color = UiArt.RED if price.is_short_of(type) else UiArt.TEXT
		elif price == null and cost.is_empty() and upkeep.get(type, 0) > 0:
			text = "-%d/min" % upkeep[type]
			color = UiArt.RED if Economy.is_unpaid else UiArt.YELLOW
		var label: Label = _drain_labels[type]
		if label.text != text:
			label.text = text
		label.add_theme_color_override("font_color", color)
		# The amount is in the middle while there is nothing below it.
		(_resource_labels[type] as Label).position.y = 3.0 if text == "" else -1.0


## Tell about the types of natives and troubles that are new in this run, one at a time.
func _suggest_news() -> void:
	if _suggestion_left > 0.0 or _message_left > 0.0:
		return
	if Economy.shortage() > 0.0:
		suggest("Supplies", "There are not enough supplies for everybody.", UiArt.RED)
	elif Economy.is_unpaid:
		suggest("Upkeep", "There is not enough money for upkeep. Your mobile obstacles hit less hard.", UiArt.RED)
	if _suggestion_left > 0.0 or not _wave_spawner.enabled or _wave_spawner.is_done():
		return
	if _wave_spawner.waits_for_contact:
		return
	for entry: WaveEntry in _wave_spawner.current_wave().entries:
		var native := entry.enemy.display_name
		if not _suggested.has(native):
			suggest(native, "New in the next wave: %s." % native)
			return


func _show_native(unit: HordeUnit) -> void:
	var stats := PackedStringArray()
	if unit.weapon != null:
		stats.append("Damage %s" % _number(unit.weapon.ability.damage))
		if unit.weapon.ability.is_ranged():
			stats.append("Range %s" % _number(unit.weapon.ability.reach))
	if unit.speed > 0.0 and not unit.is_building():
		stats.append("Speed %.1f" % unit.speed)
	if _burning.is_burning(unit):
		stats.append("On fire!")
	_show_stats("    ".join(stats))
	var doing := "Heading for the Town Hall."
	if unit.is_building():
		doing = unit.data.description
	elif unit.state == HordeUnit.State.ATTACKING:
		doing = "Attacking."
	elif unit.territory != null:
		doing = "Guards its territory."
	_description_label.text = "%s %s" % [doing, _loot_text(unit.data)]


func _wave_text() -> String:
	if not _wave_spawner.enabled:
		return "Waves are off"
	if _wave_spawner.waits_for_contact:
		return "No locals alerted"
	if _wave_spawner.are_natives_beaten():
		return "No more waves"
	if _wave_spawner.is_done():
		return "FINAL ASSAULT"
	var number := _wave_spawner.current_wave_index() + 1
	var title := "FINAL ASSAULT" if _wave_spawner.is_assault() else "Wave %d" % number
	var wait := _wave_spawner.time_to_next_wave()
	if wait >= 0.0:
		if _wave_spawner.current_senders().is_empty():
			return "Nobody left to send"
		return "%s in %s" % [title, clock(wait)]
	return "%s: %d locals" % [title, _wave_spawner.current_wave_size()]


## A time that is left, as minutes and seconds.
static func clock(time: float) -> String:
	var seconds := ceili(time)
	return "%d:%02d" % [seconds / 60, seconds % 60]


## Fill the middle screen with the building being placed, or the selection.
func _refresh_info() -> void:
	var placing := _placer.get_active_data()
	var has_subject := true
	var training := false
	if placing != null:
		_show_building_type(
			placing, _placer.get_ghost_extraction(), AttackAbility.of(placing),
			Economy.income_per_minute(placing))
		var stats := "Health %s" % _number(placing.full_health())
		_show_stats(stats + ("    " + _stats_label.text if _stats_label.text != "" else ""))
		_health_bar.visible = false
	elif _selection.all().size() > 1:
		_show_group()
	elif _selection.building != null:
		var data: BuildingData = _selection.building.get_meta("building_data")
		_show_building_type(
			data, _gathered_by(_selection.building),
			Improvements.attack_of(_selection.building),
			Economy.income_per_minute(data, _selection.building)
		)
		if BuildGrid.is_site(_selection.building):
			_show_site(_selection.building)
		else:
			_show_health(BuildGrid.get_health(_selection.building), data.full_health())
			if _can_kill(_selection.building):
				_show_stats(_stats_label.text + "    " + _kills_text([_selection.building]))
			if TrainAbility.of(data) != null:
				training = _show_queue(_training.queue_of(_selection.building))
			var note := _work_text(_selection.building)
			if note != "":
				_show_stats(note + ("    " + _stats_label.text if training else ""))
	elif _selection.unit != null:
		var unit := _selection.unit
		_portrait.show_type(unit.data)
		_name_label.text = unit.data.display_name
		_name_label.add_theme_color_override("font_color", UiArt.RED)
		_show_native(unit)
		_show_health(unit.hp, unit.data.max_health)
	elif _selection.own_unit != null:
		var unit := _selection.own_unit
		_portrait.show_type(unit.data)
		_name_label.text = unit.data.display_name
		_name_label.add_theme_color_override("font_color", UiArt.TEXT)
		var doing := "On guard."
		if unit.ride != null:
			doing = (
				"Riding an elevator." if unit.ride.is_aboard else "Waiting for the elevator.")
		elif unit.is_climbing():
			doing = "Climbing. It can't fight here."
		elif unit.prey != null:
			doing = "Attacking the %s." % unit.prey.data.display_name
		elif unit.pack_left > 0.0:
			doing = "Packing up."
		elif unit.camp != null and not unit.is_dug_in() and unit.dug_for > 0.0:
			doing = "Digging in, %d%% done." % int(unit.dug_for / unit.dig_in.dig_time * 100.0)
		elif unit.target != null:
			doing = "Fighting."
		elif unit.is_dug_in():
			doing = "Dug in."
		elif BuildGrid.has_stand(unit):
			doing = "In a shield wall." if unit.is_walled else "Closing the way."
		elif unit.block != null and not unit.is_under_way and not unit.mover.is_walking():
			doing = "Lining up."
		elif unit.order == PlayerUnit.Order.HOLD:
			doing = "Holding its ground."
		elif _construction.job_of(unit) != null:
			doing = "%s the %s." % [
				"Heading for" if unit.mover.is_walking()
				else "Repairing" if _construction.is_repairer(unit) else "Building",
				_construction.job_of(unit).display_name
			]
		elif _forestry.has_job(unit):
			doing = "Heading for the trees." if unit.mover.is_walking() else "Felling trees."
		elif _gathering.job_of(unit) != null:
			doing = _gathering_text(unit)
		elif unit.order == PlayerUnit.Order.PATROL:
			doing = "On patrol."
		elif unit.is_under_way and unit.order == PlayerUnit.Order.ADVANCE:
			doing = "Fighting its way to where you sent it."
		elif unit.is_under_way:
			doing = "Going where you sent it."
		elif unit.is_off_duty and unit.weapon == null:
			doing = "Waiting for your next order."
		elif unit.mover.is_walking():
			doing = "Walking to its post."
		elif BuildAbility.of(unit.data) != null:
			doing = "Waiting for something to build."
		elif GatherAbility.of(unit.data) != null:
			doing = "Found no way to any %s and back." % (
				Economy.display_name(GatherAbility.of(unit.data).resource).to_lower())
		_doing = doing
		_show_health(unit.hp, unit.max_health())
	else:
		has_subject = false
		_portrait.show_type(null)

	_info_panel.visible = has_subject
	for part: Control in [_name_label, _health_label, _stats_label, _description_label]:
		part.visible = has_subject
	_health_label.visible = has_subject and placing == null
	# Upkeep is among the stats.
	if _placing_price.visible != (placing != null):
		_placing_price.show_price(Price.create(placing.cost) if placing != null else null)
	_queue_row.visible = training
	if training:
		_description_label.visible = false
	if not has_subject:
		_health_bar.visible = false
	_show_tiles(placing == null and _selection.all().size() == 1)
	_icons.visible = placing == null and _selection.all().size() > 1
	_stats_label.position = Vector2(12.0, STATS_TOP)
	if _icons.visible:
		_health_bar.visible = false
		_health_label.visible = false
		_description_label.visible = false
		# Behind the name, in the same line.
		_stats_label.position = Vector2(24.0 + UiArt.text_width(_name_label.text, 3), 6.0)


## Show what a selected unit, tower or walking building can do as tiles, in place of stats and
## description.
func _show_tiles(is_single: bool) -> void:
	var building := _selection.building if is_single else null
	var unit := _selection.own_unit if is_single else null
	var data: BuildingData = null if building == null else building.get_meta("building_data")
	var is_tower := data != null and not data.improvements.is_empty()
	var is_shown := unit != null or (
		data != null and not BuildGrid.is_site(building) and Improvements.attack_of(building) != null
		and (is_tower or MoveAbility.of(data) != null) and TrainAbility.of(data) == null)
	for part: Control in [_stat_tiles, _aim_label, _kills_label]:
		part.visible = is_shown
	_path_lamps.visible = unit != null and not unit.data.upgrades.is_empty()
	# What it does can take a long line.
	_health_bar.size.x = 100.0 if is_shown else 170.0
	if not is_shown:
		return
	_health_label.position.x = 120.0
	_stats_label.visible = false
	_description_label.visible = false
	var facts := PackedStringArray()
	var upkeep := UpkeepAbility.of(data if unit == null else unit.data)
	if upkeep != null:
		facts.append("-%s/min" % Economy.describe(upkeep.per_minute))
	if unit == null:
		_stat_tiles.show_building(building, _improvements.jobs_of(building))
		facts.append(_kills_text([building]))
		# The tiles of a tower show how its upgrades are going.
		var work := _repair_text(building) if is_tower else _work_text(building)
		_aim_label.text = work if work != "" else (
			"Target: %s" % TowerSystem.AIM_NAMES[_tower_system.aim_of(building)])
	else:
		_stat_tiles.show_unit(unit, _gathering.work_time_of(unit))
		if _can_kill(unit):
			facts.append(_kills_text([unit]))
		_aim_label.text = ("On fire! %s" % _doing) if _burning.is_burning(unit) else _doing
		_path_lamps.position.x = 24.0 + UiArt.text_width(_name_label.text, 3)
		_path_lamps.queue_redraw()
	_aim_label.add_theme_color_override(
		"font_color", UiArt.RED if unit != null and _burning.is_burning(unit) else UiArt.TEXT_DIM)
	_kills_label.text = "   ".join(facts)
	_aim_label.offset_left = _health_label.position.x + _health_label.get_minimum_size().x + 12.0


## A lamp for each step of the upgrades of the selected type of unit, lit for those it has.
func _draw_path_lamps() -> void:
	if _selection == null or _selection.own_unit == null:
		return
	var data := _selection.own_unit.data
	var steps := 0
	for upgrade: UnitUpgradeData in data.upgrades:
		steps = maxi(steps, upgrade.level)
	for i: int in range(steps):
		var lamp := Rect2(i * 12.0, 0.0, 10.0, 10.0)
		_path_lamps.draw_rect(lamp, UiArt.OUTLINE)
		_path_lamps.draw_rect(lamp.grow(-1.0), UiArt.GOLD if i < Progress.upgrades_of(data.id).size()
			else UiArt.METAL_LIGHT.darkened(0.45))


## What the one that leads the selection is, because the tiles leave no room for that.
func _explain_portrait() -> PackedStringArray:
	var lead: Variant = _selection.leader() if _placer.get_active_data() == null else null
	if lead == null:
		return PackedStringArray(["", "", ""])
	var data := SelectionIcons.Cell.data_of(lead) as EntityData
	return PackedStringArray([data.display_name, "", data.description])


func _explain_path() -> PackedStringArray:
	if _selection.own_unit == null:
		return PackedStringArray(["", "", ""])   # it has just died
	var parts := PackedStringArray()
	for upgrade: UnitUpgradeData in Progress.upgrades_of(_selection.own_unit.data.id):
		var effect := upgrade.effect_text()
		parts.append("%s%s." % [upgrade.level_name(), " (%s)" % effect if effect != "" else ""])
	return PackedStringArray([
		"Upgrades", "", " ".join(parts) if not parts.is_empty()
		else "None yet. The building that trains this type makes them, for all of them at once."])


func _explain_tile(tile: StatTiles.Tile) -> PackedStringArray:
	var what := tile.what
	if what == null:
		return PackedStringArray([tile.title, "", tile.help])
	var text := what.description
	if tile.level > 0:
		text += " Now %s." % what.steps[tile.level - 1].describe()
	if tile.level < what.steps.size():
		text += " %s: %s." % [what.level_name(tile.level + 1), what.steps[tile.level].describe()]
	return PackedStringArray([
		tile.title if tile.level == 0 else what.level_name(tile.level),
		"[%s]" % what.hotkey if tile.level < what.steps.size() else "", text])


## How the repairs of a building are going, or "" if there are none.
func _repair_text(building: Node3D) -> String:
	if not _repairs.is_repairing(building):
		return ""
	return (
		"Being repaired" if _repairs.is_worked_on(building)
		else "A worker is coming to repair it" if _construction.workers_on(building) > 0
		else "Waiting for a worker to repair it")


## What a finished building is busy with, besides training, or "".
func _work_text(building: Node3D) -> String:
	var parts := PackedStringArray()
	if ElevatorAbility.of(building.get_meta("building_data")) != null:
		var users := _elevators.users_of(building)
		if not _elevators.is_working(building):
			parts.append("Out of order: something is in the way at its foot or on top")
		elif users > 0:
			parts.append("%d waiting or on board" % users)
	if _lowering.is_waiting(building):
		parts.append("Comes up once nobody is on it")
	elif BuildGrid.is_lowered(building):
		parts.append("Lowered: everybody can pass")
	if _repairs.is_repairing(building):
		parts.append(_repair_text(building))
	if _upgrades.is_upgrading(building):
		parts.append("Upgrading to %s: %ds left" % [
			_upgrades.next_of(building).display_name, ceili(_upgrades.time_left(building))
		])
	var improving := _improvements.jobs_of(building)
	for what: ImprovementData in improving:
		parts.append("%s: %ds" % [
			what.level_name(Improvements.level_of(building, what) + 1), ceili(improving[what])
		])
	if _research.is_busy(building):
		parts.append("Researching %s: %ds left" % [
			_research.tech_of(building).display_name, ceili(_research.time_left(building))
		])
	if _orbit.is_busy(building):
		var shipment := _orbit.shipment_of(building)
		parts.append("%s: %ds left" % [shipment.display_name, ceili(_orbit.time_left(building))])
	return "    ".join(parts)


## Fill in several things that are selected together.
func _show_group() -> void:
	var lead: Variant = _selection.leader()
	var data := SelectionIcons.Cell.data_of(lead)
	var alike := _selection.alike(lead)
	_portrait.show_type(data)
	_name_label.text = "%d x %s" % [alike.size(), data.display_name]
	_name_label.add_theme_color_override(
		"font_color", UiArt.RED if _selection.unit != null else UiArt.TEXT)
	var subgroups := _selection.subgroups()
	var leading := 0
	for i: int in range(subgroups.size()):
		var type := SelectionIcons.Cell.data_of(subgroups[i][0]) as EntityData
		if type == data and subgroups[i].has(lead):
			leading = i
		_icon_studio.add(type)   # natives and later levels have no button that asked for one
	_icons.show_types(subgroups, leading, _condition_of)

	# About those that lead.
	var notes := PackedStringArray()
	if lead is Node3D and Improvements.describe_levels(lead) != "":
		notes.append(Improvements.describe_levels(lead))
	var in_training := 0
	var upgrading := 0
	var lowered := 0
	for thing: Variant in alike:
		if thing is Node3D and not BuildGrid.is_site(thing):
			in_training += _training.queue_of(thing).size()
			lowered += int(BuildGrid.is_lowered(thing))
			upgrading += int(
				_upgrades.is_upgrading(thing) or not _improvements.jobs_of(thing).is_empty())
	if lead is Node3D and BuildGrid.is_site(lead):
		notes.append("not finished")
	if upgrading > 0:
		notes.append("Upgrading %d" % upgrading)
	if lowered > 0:
		notes.append("%d lowered" % lowered)
	if in_training > 0:
		notes.append("Training %d" % in_training)
	if notes.is_empty() and _can_kill(lead):
		notes.append(_kills_text(alike))
	_show_stats("   ".join(notes))


## The health of something as a fraction, or how far a site is.
func _condition_of(thing: Variant) -> float:
	if thing is Node3D:
		if BuildGrid.is_site(thing):
			return _construction.progress_of(thing)
		return BuildGrid.get_health(thing) / (thing.get_meta("building_data") as BuildingData).full_health()
	return maxf(thing.hp, 0.0) / (
		thing.max_health() if thing is PlayerUnit else thing.data.max_health)


func _explain_icon(cell: SelectionIcons.Cell) -> PackedStringArray:
	var first: Variant = cell.things[0]
	var data := SelectionIcons.Cell.data_of(first)
	var levels := Improvements.describe_levels(first) if first is Node3D else ""
	return PackedStringArray([
		data.display_name if cell.things.size() == 1 else "%d x %s" % [cell.things.size(), data.display_name],
		"[Tab]" if not cell.leads else "",
		"%s%s Shift-click takes %s out." % [
			levels + ". " if levels != "" else "",
			"Click to select only %s." % ("this" if cell.things.size() == 1 else "these") if cell.leads
			else "Click to command this type.",
			"it" if cell.things.size() == 1 else "them",
		],
	])


## Whether a unit or building of the player has anything to hurt natives with.
static func _can_kill(thing: Variant) -> bool:
	if thing is PlayerUnit:
		return thing.weapon != null
	if not thing is Node3D or BuildGrid.is_site(thing):
		return false
	return (
		Improvements.attack_of(thing) != null
		or StompAbility.of(thing.get_meta("building_data")) != null)


## What several units or buildings have killed together.
static func _kills_text(things: Array) -> String:
	var kills := 0
	for thing: Variant in things:
		kills += (KillCount.of_building(thing) if thing is Node3D else thing.count as KillCount).kills
	return "Killed %d" % kills


func _gathering_text(unit: PlayerUnit) -> String:
	var job := _gathering.job_of(unit)
	if job.is_returning:
		return "Bringing back %s." % Economy.describe(_gathering.loads()[unit])
	var what := Economy.display_name(GatherAbility.of(unit.data).resource).to_lower()
	return ("Heading for %s." if unit.mover.is_walking() else "Gathering %s.") % what


## Fill in how far along a building is that is not finished.
func _show_site(building: Node3D) -> void:
	var done := _construction.progress_of(building)
	_shown_health = done
	_health_label.text = "%d%% built" % floori(done * 100.0)
	_health_label.position.x = 192.0
	_health_bar.visible = true
	_health_bar.queue_redraw()
	var workers := _construction.workers_on(building)
	if done >= 1.0:
		_show_stats("Another building is in the way")
	elif workers > 0:
		_show_stats("%d worker%s on it" % [workers, "" if workers == 1 else "s"])
	elif _construction.worker_count() == 0:
		_show_stats("Needs a worker. Train one at the Town Hall.")
	elif not _construction.has_willing_worker():
		_show_stats("Your workers were told to stop. Send one here with a right click.")
	else:
		_show_stats("Waiting for a worker who can get here")


## Fill in what the selected building is training. Returns false if it is idle.
func _show_queue(queue: Array[UnitData]) -> bool:
	if queue.is_empty():
		var hint := "A right click moves its flag."
		if _forestry.is_clearing(_selection.building):
			hint = "%d cells of forest at the flag for new Woodcutters to clear." % _forestry.cells_left(_selection.building)
		elif Forestry.trains_woodcutters(_selection.building.get_meta("building_data")):
			hint = "Right-click a dense forest to have new Woodcutters clear it."
		# The Town Hall's figures matter more, so the hint goes below them.
		if _stats_label.text == "":
			_show_stats(hint)
		else:
			_description_label.text += " " + hint
		return false
	var left := _training.time_left(_selection.building)
	_training_done = 1.0 - left / queue[0].train_time
	_training_bar.queue_redraw()
	if left > 0.0:
		_show_stats("Training %s: %ds left" % [queue[0].display_name, ceili(left)])
	else:
		_show_stats("%s can't get out: every side is built up" % queue[0].display_name)
	while _queue_buttons.size() < queue.size():
		_add_queue_button()
	for i: int in range(_queue_buttons.size()):
		var button := _queue_buttons[i]
		button.visible = i < queue.size()
		if button.visible:
			var icon := UiArt.icon(queue[i].id, queue[i].color)
			if button.icon != icon:
				button.icon = icon
	return true


## What killing an enemy yields, in words.
func _loot_text(data: EnemyData) -> String:
	var text := "Yields %s" % Economy.describe(data.loot)
	var choices := PackedStringArray()
	for choice: LootChoice in data.loot_choices:
		choices.append(Economy.describe(choice.amounts))
	if not choices.is_empty():
		text += ", plus one of: %s" % ", ".join(choices)
	return text + "."


## What the gatherers of a building bring in a minute, or will once it is finished.
func _gathered_by(building: Node3D) -> Dictionary:
	if BuildGrid.is_site(building):
		return _gathering.expected_at(
			building.get_meta("building_data"), BuildGrid.footprint_of(building))
	return _gathering.income_of(building)


## What there is to gather around the building that is being placed or selected.
func _left_for(data: BuildingData) -> int:
	if _placer.get_active_data() == data:
		if _placer.plan.is_empty():
			return 0
		return _gathering.left_around(
			ExtractAbility.of(data).resource, (_placer.plan.back() as PlannedBuilding).footprint())
	var building := _selection.building
	if BuildGrid.is_site(building) or BuildGrid.is_walking(building):
		return _gathering.left_around(
			ExtractAbility.of(data).resource, BuildGrid.footprint_of(building))
	return _gathering.left_near(building)


## gathered is what this building's gatherers bring in a minute, or what the first one would
## where it is being placed. attack is what it shoots with, or null. income is what it brings in
## a minute by itself.
func _show_building_type(
	data: BuildingData, gathered: Dictionary, attack: AttackAbility, income: Dictionary
) -> void:
	_portrait.show_type(data)
	_name_label.text = data.display_name
	_name_label.add_theme_color_override("font_color", UiArt.TEXT)
	_description_label.text = data.description
	var stats := PackedStringArray()
	if attack != null:
		stats.append("Damage %s%s%s" % [
			_number(attack.damage),
			"" if attack.types.is_empty() else " " + ArmorAbility.describe(attack.types),
			" within %s" % _number(attack.splash) if attack.splash > 0.0 else ""
		])
		stats.append("Range %s%s" % [
			_number(attack.least_reach) + " to " if attack.least_reach > 0.0 else "",
			_number(attack.reach)
		])
		if attack.weakens():
			stats.append("Full damage up to %s" % _number(attack.full_reach))
		stats.append("Fires every %ss" % _number(attack.interval))
	if not income.is_empty():
		stats.append("+%s a minute" % Economy.describe(income))
	var extract := ExtractAbility.of(data)
	if extract != null and gathered.is_empty():
		stats.append("No free %s can be reached" % Economy.display_name(extract.resource).to_lower())
	elif extract != null and gathered[extract.resource] == 0:
		stats.append("Nobody is gathering for it")
	elif extract != null:
		stats.append("About +%s a minute" % Economy.describe(gathered))
	if extract != null:
		var left := _left_for(data)
		stats.append("%d left nearby" % left if left > 0 else "Nothing left nearby")
	var move := MoveAbility.of(data)
	if move != null:
		stats.append("Speed %s" % _number(move.speed))
	var armor := ArmorAbility.of(data)
	if armor != null and armor.kind != ArmorAbility.Kind.BUILDING:
		stats.append("%s armor" % ArmorAbility.KIND_NAMES[armor.kind])
	var elevator := ElevatorAbility.of(data)
	if elevator != null:
		stats.append("Carries %d at a time" % elevator.room)
	var stomp := StompAbility.of(data)
	if stomp != null:
		stats.append("Stomps for %s" % _number(stomp.damage))
	var mend := MendAbility.of(data)
	if mend != null:
		stats.append("Heals %s every %ss" % [_number(mend.amount), _number(mend.interval)])
	var supplies := SuppliesAbility.of(data)
	if supplies != null:
		stats.append("Provides %d supplies" % supplies.amount)
	var upkeep := UpkeepAbility.of(data)
	if upkeep != null:
		stats.append("-%s/min" % Economy.describe(upkeep.per_minute))
	var territory := TerritoryAbility.of(data)
	if territory != null:
		stats.append("Build radius %s" % _number(territory.radius))
	var govern := GovernAbility.of(data)
	if govern != null and _government != null:
		stats.append("Policies: %d of %d" % [_government.policies().size(), govern.policy_slots])
	_show_stats("    ".join(stats))


## True if a unit is selected that closes the way right now.
func _is_standing() -> bool:
	return _selection.own_unit != null and BuildGrid.has_stand(_selection.own_unit)


## The description starts right below the stats, which can take two lines.
func _show_stats(text: String) -> void:
	_stats_label.text = text
	_description_label.offset_top = STATS_TOP + 2.0 + (
		0.0 if text == "" else _stats_label.get_line_count() * STATS_LINE)


func _show_health(hp: float, max_hp: float) -> void:
	_shown_health = hp / max_hp
	_health_label.text = "%d / %d" % [ceili(hp), ceili(max_hp)]
	_health_label.position.x = 192.0
	_health_bar.visible = true
	_health_bar.queue_redraw()


## 4.0 as "4" and 0.8 as "0.8".
func _number(value: float) -> String:
	return UiArt.number(value)


## True while something is selected that can be demolished.
func can_demolish() -> bool:
	return not _placer.is_placing() and is_building_selected() and _selection.buildings.any(
		func(building: Node3D) -> bool:
			return not (building.get_meta("building_data") as BuildingData).unique)


func _refresh_commands() -> void:
	for category: int in _category_buttons:
		_category_buttons[category].visible = (
			not is_category_open() and not is_building_selected()
			and (_selection == null or _selection.own_unit == null or _build_menu_of_units)
		)
	for data: BuildingData in _build_buttons:
		_build_buttons[data].visible = data.category == _open_category
	_refresh_orders()
	if _placer == null or _repairs == null:
		return   # still being set up
	_refresh_actions()
	var placing := _placer.get_active_data()
	for data: BuildingData in _build_buttons:
		var button: ConsoleButton = _build_buttons[data]
		if button.active != (data == placing):
			button.active = data == placing
	_from_edge_button.visible = is_from_edge_open()
	var first_point := UiArt.icon("from_edge" if _placer.from_edge else "from_center")
	if _from_edge_button.icon != first_point:
		_from_edge_button.icon = first_point
	for tool: BuildingPlacer.Tool in _wall_tool_buttons:
		var button: ConsoleButton = _wall_tool_buttons[tool]
		button.visible = are_wall_tools_open()
		if button.active != (tool == _placer.tool):
			button.active = tool == _placer.tool
	_demolish_button.visible = can_demolish()
	if _demolish_button.active != _is_demolish_armed():
		_demolish_button.active = _is_demolish_armed()
	_back_button.visible = is_menu_open() or can_let_go()
	_cancel_button.visible = placing != null or _unit_orders.is_aiming() or _is_making()
	# A button that disappears under the cursor does not report the mouse leaving.
	if _tooltip.visible:
		var hovered := _root.get_viewport().gui_get_hovered_control()
		_tooltip.visible = hovered == _tooltip_owner and hovered.is_visible_in_tree()


func _refresh_actions() -> void:
	var actions := open_actions()
	for slot: int in range(_action_buttons.size()):
		var button := _action_buttons[slot]
		button.visible = slot < actions.size()
		if not button.visible:
			continue
		var action := actions[slot]
		var icon := UiArt.icon(_icon_of(action), action.color)
		var key := key_of(action)
		var active := _is_active(action)
		var dimmed := _is_dimmed(action)
		button.price = _price_of(action)
		if action is ImprovementData:
			var what := action as ImprovementData
			button.show_level(what.shown_level(_level_of(what)), what.shown_levels())
		elif action is UnitUpgradeData:
			button.show_level(1 if Progress.knows(action.id) else 0, 1)
		else:
			button.show_level(0, 0)
		if (
			button.icon != icon or button.hotkey != key or button.active != active
			or button.dimmed != dimmed
		):
			button.icon = icon
			button.hotkey = key
			button.active = active
			button.dimmed = dimmed
			if _tooltip.visible and _tooltip_owner == button:
				button.mouse_entered.emit()   # it says something else now


func _icon_of(action: EntityData) -> String:
	if action.icon != "":
		return action.icon
	return "upgrade" if action is BuildingData else action.id


## True for what is going on now.
func _is_active(action: EntityData) -> bool:
	if action is BuildingData:
		return _selection.leading_buildings().all(
			func(building: Node3D) -> bool: return _upgrades.next_of(building) == action)
	if action is ImprovementData:
		return (
			_improvements.next_in(_selection.leading_buildings(), action).is_empty()
			and _selection.leading_buildings().any(_improvements.is_improving.bind(action))
		)
	if action is TechData:
		return _research.is_researching(action)
	if action is ShipmentData:
		return _orbit.shipment_of(_selection.building) == action
	if action is CommandData and (action as CommandData).kind == CommandData.Kind.REPAIR:
		return _selection.buildings.any(_repairs.is_repairing)
	return false


## True for what can't be done now. It can still be clicked, to hear why.
func _is_dimmed(action: EntityData) -> bool:
	if _is_active(action):
		return false
	if action is ShipmentData:
		var shipment := action as ShipmentData
		var ability := OrbitAbility.of(_selection.building.get_meta("building_data"))
		return (
			_orbit.is_busy(_selection.building)
			or not Economy.can_afford(Orbit.cost_of(ability, shipment))
			or (not shipment.is_up and _orbit.amount(shipment.resource) < shipment.amount)
		)
	if action == BuildingActions.LOWER:
		return Progress.problem(action) != "" or _lowering.lowerable(_selection.buildings).is_empty()
	if action == BuildingActions.RAISE:
		return (
			Progress.problem(action) != "" or _lowering.rest_left() > 0.0
			or _lowering.raisable(_selection.buildings).is_empty())
	if action is CommandData:
		return (
			(action as CommandData).kind == CommandData.Kind.REPAIR
			and not _selection.buildings.any(_repairs.is_damaged)
		)
	if action is ImprovementData:
		var what := action as ImprovementData
		var level := _level_of(what)
		return level == what.steps.size() or (
			not Economy.can_afford(what.steps[level].cost)
			or what.steps[level].problem() != ""
		)
	if action is TechData and _research.problem(action) != "":
		return true
	return (
		not Economy.can_afford(action.cost) or Progress.problem(action) != ""
		or (action is UnitData and not Economy.can_support((action as UnitData).population))
	)


func _refresh_orders() -> void:
	var is_open := are_orders_open()
	for command: UnitOrders.Command in _order_buttons:
		_order_buttons[command].visible = is_open and (
			command not in [
				UnitOrders.Command.TURN, UnitOrders.Command.DIG_IN, UnitOrders.Command.SHIELD_WALL]
			or not _unit_orders.able_to(command).is_empty()
		)
	_build_menu_button.visible = is_open and _can_units_build()
	if not is_open:
		return
	var is_holding := _selection.own_units.all(
		func(unit: PlayerUnit) -> bool:
			return unit.order == PlayerUnit.Order.HOLD and unit.camp == null)
	var is_dug_in := _selection.own_units.all(
		func(unit: PlayerUnit) -> bool: return unit.camp != null)
	var with_shields := _unit_orders.able_to(UnitOrders.Command.SHIELD_WALL)
	var is_walled := not with_shields.is_empty() and with_shields.all(
		func(unit: PlayerUnit) -> bool: return unit.is_walled)
	for command: UnitOrders.Command in _order_buttons:
		var button: ConsoleButton = _order_buttons[command]
		var active := _unit_orders.is_aiming(command) or (
			command == UnitOrders.Command.HOLD and is_holding
		) or (command == UnitOrders.Command.DIG_IN and is_dug_in) or (
			command == UnitOrders.Command.SHIELD_WALL and is_walled)
		if button.active != active:
			button.active = active
		var dimmed := not _unit_orders.can_follow(command)
		if button.dimmed != dimmed:
			button.dimmed = dimmed


func _refresh_resources() -> void:
	for type: String in _resource_labels:
		var text := str(Economy.amount(type))
		if type == Economy.SUPPLIES:
			text = "%d/%s" % [Economy.supplies_used, text]
			_resource_labels[type].add_theme_color_override(
				"font_color", UiArt.RED if Economy.shortage() > 0.0 else UiArt.TEXT)
		elif type == Economy.MONEY:
			_resource_labels[type].add_theme_color_override(
				"font_color", UiArt.RED if Economy.is_unpaid else UiArt.TEXT)
		_resource_labels[type].text = text
	_refresh_affordability()


func _refresh_affordability() -> void:
	for data: BuildingData in _build_buttons:
		var dimmed := not Economy.can_afford(data.cost) or Progress.problem(data) != ""
		_build_buttons[data].price = Price.of(data)
		if _build_buttons[data].dimmed != dimmed:
			_build_buttons[data].dimmed = dimmed


func _on_building_damaged(node: Node3D, _hp: float) -> void:
	if _attack_warning_left > 0.0:
		return
	_attack_warning_left = ATTACK_WARNING_INTERVAL
	var data: BuildingData = node.get_meta("building_data")
	ping(node.position)
	# Don't cover the instructions while something is being placed.
	if _placer == null or not _placer.is_placing():
		show_message("%s under attack!" % data.display_name, UiArt.RED)


func _on_unit_lost(unit: PlayerUnit) -> void:
	ping(unit.position)
	if not _placer.is_placing():
		show_message("%s lost!" % unit.data.display_name, UiArt.RED)


func _on_building_destroyed(node: Node3D, data: BuildingData) -> void:
	ping(node.position)
	if _placer == null or not _placer.is_placing():
		show_message("%s destroyed!" % data.display_name, UiArt.RED)


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

func save() -> Dictionary:
	return {
		"kills": _kill_count, "alerts": _alerts, "is_tracker_hidden": _is_tracker_hidden,
		"suggested": _suggested,
	}


func restore(saved: Dictionary) -> void:
	_kill_count = saved["kills"]
	_alerts.assign(saved["alerts"])
	_suggested = saved["suggested"]
	if saved["is_tracker_hidden"]:
		toggle_tracker()
