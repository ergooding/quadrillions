## GovernmentWindow — every policy and order side by side, with what it gives and takes and
## whether it can be issued, what is in force, and what all of it adds up to. It only shows and
## asks; main.gd has Government carry it out.
class_name GovernmentWindow
extends ModalWindow

## The player wants to issue a decree, or take back a policy.
signal decree_requested(decree: DecreeData)

const COLUMNS: int = 4
const PLATE_WIDTH: float = 1120.0
const GAP: float = 6.0
const HEADING: float = 22.0
const CARD_HEIGHT: float = 186.0
const SLOT_HEIGHT: float = 54.0
const FACTION_HEIGHT: float = 48.0
const FOOT_HEIGHT: float = 46.0

# Injected before it is added.
var government: Government = null
var town_hall: Node3D = null

var _cards: Array[DecreeCard] = []
var _slots: Array[Control] = []
var _totals: Dictionary = {}   # StatBonus.Stat -> Label
var _foot: Label = null
## The card under the cursor, or null.
var _pointed: DecreeCard = null


func _ready() -> void:
	# Below the Handbook, which can open over it.
	layer = 40
	var decrees := GovernAbility.of(_data()).decrees
	var policies := decrees.filter(func(decree: DecreeData) -> bool: return decree.is_policy)
	var orders := decrees.filter(func(decree: DecreeData) -> bool: return not decree.is_policy)
	var policy_rows := ceili(float(policies.size()) / COLUMNS)
	# The totals stand beside the orders and take half of the width.
	var order_columns := COLUMNS / 2
	var order_rows := maxi(1, ceili(float(orders.size()) / order_columns))
	make_plate(Vector2(PLATE_WIDTH, HEAD_HEIGHT + SLOT_HEIGHT + HEADING * 3.0 + GAP * 4.0
		+ (policy_rows + order_rows) * (CARD_HEIGHT + GAP) + FACTION_HEIGHT + FOOT_HEIGHT), "Government")

	var y := HEAD_HEIGHT
	_add_slots(y)
	y += SLOT_HEIGHT + GAP
	_add_heading("Policies stay in force and give more over time, until you take them back", EDGE, y)
	y += HEADING
	_add_cards(policies, COLUMNS, y)
	y += policy_rows * (CARD_HEIGHT + GAP)
	_add_heading("Orders work at once", EDGE, y)
	_add_heading("All bonuses together", EDGE + order_columns * (_card_width() + GAP), y)
	y += HEADING
	_add_cards(orders, order_columns, y)
	_add_totals(EDGE + order_columns * (_card_width() + GAP), y, order_rows * (CARD_HEIGHT + GAP) - GAP)
	y += order_rows * (CARD_HEIGHT + GAP)
	_add_heading("From the faction, for the whole campaign", EDGE, y)
	y += HEADING
	_add_faction(y)
	y += FACTION_HEIGHT + GAP
	_foot = UiArt.label("", UiArt.TEXT)
	_foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	plate.screens.append(Rect2(EDGE, y + 5.0, PLATE_WIDTH - EDGE * 2.0, -EDGE))
	_foot.position = Vector2(EDGE + 6.0, y + 5.0)
	_foot.size.x = PLATE_WIDTH - EDGE * 2.0 - 12.0
	plate.add_child(_foot)

	add_right_button("Handbook", 106.0, func() -> void: HandbookWindow.open(get_tree(), "Government"))
	refresh()


## Every key belongs to the window while it is open.
func _input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	get_viewport().set_input_as_handled()
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_ESCAPE, KEY_F2:
			close()
			return
		KEY_F1:
			HandbookWindow.open(
				get_tree(), _pointed.decree.display_name if _pointed != null else "Government")
			return
	for card: DecreeCard in _cards:
		if key.keycode == OS.find_keycode_from_string(card.decree.hotkey):
			decree_requested.emit(card.decree)
			return


## Show how things stand after something was decreed or refused.
func refresh(message: String = "", color: Color = UiArt.TEXT) -> void:
	for card: DecreeCard in _cards:
		card.show_state(
			government.state_of(_data(), card.decree), _status_of(card.decree),
			government.step_of(card.decree))
	for slot: Control in _slots:
		slot.queue_redraw()
	_refresh_totals()
	if message != "":
		_tell(message, color)
	else:
		_describe()


func _data() -> BuildingData:
	return town_hall.get_meta("building_data")


static func _card_width() -> float:
	return (PLATE_WIDTH - EDGE * 2.0 - GAP * (COLUMNS - 1)) / COLUMNS


# ---------------------------------------------------------------------------
# Its parts
# ---------------------------------------------------------------------------

func _add_heading(text: String, x: float, y: float) -> void:
	var label := UiArt.label(text, UiArt.PRINT)
	label.position = Vector2(x + 4.0, y)
	plate.add_child(label)


func _add_cards(decrees: Array, columns: int, y: float) -> void:
	var card_size := Vector2(_card_width(), CARD_HEIGHT)
	for i: int in range(decrees.size()):
		var card := DecreeCard.create(decrees[i], card_size)
		card.position = Vector2(EDGE, y) + Vector2(i % columns, i / columns) * (
			card_size + Vector2.ONE * GAP
		)
		card.pressed.connect(func() -> void: decree_requested.emit(card.decree))
		card.mouse_entered.connect(func() -> void: _point_at(card))
		card.mouse_exited.connect(func() -> void:
			if _pointed == card:
				_point_at(null))
		plate.add_child(card)
		_cards.append(card)


## A place for every policy that this Town Hall has room for, or a later level would have.
func _add_slots(y: float) -> void:
	var most := 0
	for type: BuildingData in _later_types():
		most = maxi(most, GovernAbility.of(type).policy_slots)
	var width := (PLATE_WIDTH - EDGE * 2.0 - GAP * (most - 1)) / most
	for i: int in range(most):
		var slot := Control.new()
		slot.position = Vector2(EDGE + i * (width + GAP), y)
		slot.size = Vector2(width, SLOT_HEIGHT)
		slot.texture_filter = UiArt.FILTER
		slot.draw.connect(_draw_slot.bind(slot, i))
		slot.gui_input.connect(func(event: InputEvent) -> void:
			if (
				event is InputEventMouseButton and event.pressed
				and event.button_index == MOUSE_BUTTON_LEFT and i < government.policies().size()
			):
				decree_requested.emit(government.policies()[i]))
		plate.add_child(slot)
		_slots.append(slot)


func _draw_slot(slot: Control, index: int) -> void:
	var rect := Rect2(Vector2.ZERO, slot.size)
	UiArt.draw_screen(slot, rect.grow(-4.0))
	var policies := government.policies()
	var lines := ["Room for a policy", "Pick one below"]
	var color := UiArt.GREEN
	if index < policies.size():
		lines = [policies[index].display_name, "Step %d of %d. Click to end it" % [
			government.step_of(policies[index]), policies[index].most_steps]]
		color = UiArt.INK
		slot.draw_texture(UiArt.icon(policies[index].id, policies[index].color), Vector2(10.0, 6.0))
		UiArt.draw_bevel(slot, rect.grow(-4.0), UiArt.AMBER, UiArt.AMBER)
	elif index >= GovernAbility.of(_data()).policy_slots:
		var names := _names_with(
			func(govern: GovernAbility) -> bool: return govern.policy_slots > index)
		lines = ["Needs " + names[0], "or %s" % " or ".join(names.slice(1)) if names.size() > 1 else ""]
		color = UiArt.TEXT_DIM
	var font := UiArt.font(2)
	var x := 72.0 if index < policies.size() else 16.0
	for i: int in range(lines.size()):
		slot.draw_string(
			font, Vector2(x, 24.0 + i * 20.0), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1,
			font.fixed_size, color if i == 0 else UiArt.TEXT_DIM
		)


## Every number that something can change, in two columns.
func _add_totals(x: float, y: float, height: float) -> void:
	var width := PLATE_WIDTH - EDGE - x
	plate.screens.append(Rect2(x, y, width, height))
	var stats := StatBonus.NAMES.keys()
	var rows := ceili(stats.size() / 2.0)
	for i: int in range(stats.size()):
		var stat: StatBonus.Stat = stats[i]
		var row := UiArt.label("", UiArt.TEXT_DIM)
		row.position = Vector2(x + 10.0 + (i / rows) * width * 0.5, y + 8.0 + (i % rows) * (height - 12.0) / rows)
		row.size = Vector2(width * 0.5 - 14.0, 20.0)
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		row.mouse_entered.connect(func() -> void:
			var sources := Progress.sources_of(stat)
			_tell("%s: %s." % [
				_capital(StatBonus.NAMES[stat]),
				", ".join(sources) if not sources.is_empty() else "nothing changes it now"
			]))
		row.mouse_exited.connect(_describe)
		plate.add_child(row)
		_totals[stat] = row


## Doctrines, modifiers and infrastructure, as links. What one does shows when pointing at it.
func _add_faction(y: float) -> void:
	plate.screens.append(Rect2(EDGE, y, PLATE_WIDTH - EDGE * 2.0, FACTION_HEIGHT))
	var parts := PackedStringArray()
	for asset: FactionAsset in GameRun.setup.assets:
		parts.append("[url=%s]%s[/url]%s" % [
			asset.display_name, asset.display_name, " x %d" % asset.picks if asset.picks > 1 else ""
		])
	if parts.is_empty():
		parts.append(Handbook.with_links(
			"None. In a campaign you pick doctrines after every captured world.", ""))
	var text := HandbookWindow.make_text()
	text.position = Vector2(EDGE + 8.0, y + 4.0)
	text.size = Vector2(PLATE_WIDTH - EDGE * 2.0 - 14.0, FACTION_HEIGHT - 6.0)
	text.meta_clicked.connect(
		func(title: Variant) -> void: HandbookWindow.open(get_tree(), str(title)))
	text.meta_hover_started.connect(func(title: Variant) -> void:
		for asset: FactionAsset in GameRun.setup.assets:
			if asset.display_name == str(title):
				_tell("%s: %s." % [title, asset.effect_text()]))
	text.meta_hover_ended.connect(func(_title: Variant) -> void: _describe())
	text.text = HandbookWindow.color_links("    ".join(parts))
	plate.add_child(text)


# ---------------------------------------------------------------------------
# What it says
# ---------------------------------------------------------------------------

func _point_at(card: DecreeCard) -> void:
	_pointed = card
	_refresh_totals()
	_describe()


## The numbers now, and what they would be after a click on the card under the cursor.
func _refresh_totals() -> void:
	for stat: StatBonus.Stat in _totals:
		var label: Label = _totals[stat]
		var now := Progress.factor(stat)
		var next := _factor_after(stat)
		var text := StatBonus.percent(now) if not is_equal_approx(now, 1.0) else "0%"
		var color := UiArt.TEXT_DIM
		if not is_equal_approx(now, next):
			text += ">%s" % (StatBonus.percent(next) if not is_equal_approx(next, 1.0) else "0%")
			color = UiArt.GREEN if next > now else UiArt.RED
		elif not is_equal_approx(now, 1.0):
			color = UiArt.GREEN if now > 1.0 else UiArt.RED
		label.text = "%s %s" % [text, _short_name(stat)]
		label.add_theme_color_override("font_color", color)


func _factor_after(stat: StatBonus.Stat) -> float:
	if _pointed == null:
		return Progress.factor(stat)
	var bonuses := _pointed.decree.bonuses_at(government.step_of(_pointed.decree))
	match government.state_of(_data(), _pointed.decree):
		Government.State.IN_FORCE:
			bonuses = []
		Government.State.WAITING:
			# An order may still be at work, and can't be issued now.
			return Progress.factor(stat)
	return Progress.factor_with(stat, _pointed.decree, bonuses)


## A row has no room for the full name of everything.
static func _short_name(stat: StatBonus.Stat) -> String:
	match stat:
		StatBonus.Stat.EXTRACTION:
			return "extraction"
		StatBonus.Stat.ORGANIC_LOOT:
			return "organic loot"
		StatBonus.Stat.WALL_HEALTH:
			return "wall health"
	return StatBonus.NAMES[stat]


## About the card under the cursor, or how the window works.
func _describe() -> void:
	if _pointed == null:
		_tell("Click a card or press its letter. Point at one to see what it would change. Amber names open the handbook.", UiArt.TEXT_DIM)
		return
	var decree := _pointed.decree
	var problem := government.problem(_data(), decree)
	var parts := PackedStringArray([decree.description])
	if government.state_of(_data(), decree) == Government.State.IN_FORCE:
		var step := government.step_of(decree)
		parts.append("Click to take it back%s." % (
			", which loses the %d steps it has gained" % (step - 1) if step > 2
			else ", which loses the step it has gained" if step == 2 else ""))
	elif problem != "":
		parts.append(problem)
	elif decree.is_policy:
		parts.append("It reaches its full strength after %d minutes in force." % roundi(
			decree.step_time * (decree.most_steps - 1) / 60.0))
	var supplies := Economy.supplies_with(_factor_after(StatBonus.Stat.SUPPLIES))
	var is_short := supplies < Economy.amount(Economy.SUPPLIES) and supplies < Economy.supplies_used
	if is_short:
		parts.append("That leaves %d supplies for the %d in use, so everybody would work and fight worse." % [
			supplies, Economy.supplies_used
		])
	_tell(" ".join(parts), UiArt.RED if is_short else UiArt.TEXT)


func _status_of(decree: DecreeData) -> String:
	if government.time_left(decree) > 0:
		return "At work, %d s left" % government.time_left(decree)
	match government.state_of(_data(), decree):
		Government.State.IN_FORCE:
			var wait := government.next_step_in(decree)
			return "More in %d:%02d" % [wait / 60, wait % 60] if wait > 0 else "At full strength"
		Government.State.LOCKED:
			return "Needs %s" % _first_with_level(decree.needs_level)
		Government.State.UNKNOWN_UNITS:
			return "Units not trained yet"
		Government.State.WAITING:
			return "Again in %d s" % government.cooldown_of(decree)
		Government.State.NO_ROOM:
			return "No room"
		Government.State.NO_SUPPLIES:
			return "Not enough supplies"
		Government.State.TOO_EXPENSIVE:
			return "Too expensive"
	return "Available"


func _tell(text: String, color: Color = UiArt.TEXT) -> void:
	_foot.text = text
	_foot.add_theme_color_override("font_color", color)


## What the Town Hall is now, and everything it can still become, the nearest first.
func _later_types() -> Array[BuildingData]:
	var result: Array[BuildingData] = [_data()]
	var i := 0
	while i < result.size():
		for next: BuildingData in result[i].upgrades:
			if next not in result and GovernAbility.of(next) != null:
				result.append(next)
		i += 1
	return result


## Names of the later types whose government passes a test.
func _names_with(test: Callable) -> PackedStringArray:
	var names := PackedStringArray()
	for type: BuildingData in _later_types():
		if test.call(GovernAbility.of(type)):
			names.append(type.display_name)
	return names


func _first_with_level(level: int) -> String:
	for type: BuildingData in _later_types():
		if GovernAbility.of(type).level >= level:
			return type.display_name
	return "a higher level"


static func _capital(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)
