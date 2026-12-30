## StatTiles — what a unit, a tower or a walking building can do: a tile each for damage, range and
## so on, with an icon, a large number and how much of that comes from upgrades. For a tower, lamps
## show the levels and a bar what is being worked on. The HUD shows it for one selected thing.
class_name StatTiles
extends Control

const HEIGHT: float = 80.0
const GAP: float = 4.0
const MOST: int = 7
## With few tiles, they are this wide and the rest is for a text.
const WIDEST: float = 132.0
## Narrower ones have a small icon, or none, and smaller letters.
const ROOM_FOR_ICON: float = 120.0
const ROOM_FOR_SMALL_ICON: float = 90.0


## One of the tiles.
class Tile extends Control:
	var title: String = ""
	## What the number means.
	var help: String = ""
	## What makes it better, or null.
	var what: ImprovementData = null
	var level: int = 0
	var _icon: Texture2D = null
	var _value: String = ""
	var _note: String = ""
	var _gain: String = ""
	## How far the next level is, from 0 to 1, or less than 0 if nothing is being done.
	var _done: float = -1.0
	var _left: int = 0
	var _shown: Array = []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		texture_filter = UiArt.FILTER

	func show_stat(stat: Dictionary, building: Node3D, jobs: Dictionary) -> void:
		title = stat.title
		help = stat.get("help", "")
		what = stat.get("what")
		level = 0 if what == null else Improvements.level_of(building, what)
		_icon = UiArt.icon(stat.icon)
		_value = stat.value
		_note = stat.get("note", "")
		_gain = "" if stat.get("gain", 0) == 0 else "%+d%%" % stat.gain
		_done = -1.0
		if what != null and jobs.has(what):
			_done = 1.0 - jobs[what] / what.steps[level].time
			_left = ceili(jobs[what])
		var now := [title, _icon, what, level, _value, _note, _gain, snappedf(_done, 0.01), _left, size]
		if now != _shown:
			_shown = now
			queue_redraw()

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		draw_rect(rect, UiArt.OUTLINE)
		draw_rect(rect.grow(-1.0), UiArt.METAL_DARK)
		UiArt.draw_bevel(self, rect.grow(-1.0), UiArt.METAL, UiArt.OUTLINE)
		var x := 7.0
		if size.x >= ROOM_FOR_ICON:
			draw_texture(_icon, Vector2(3.0, 3.0))
			x = _icon.get_width() + 9.0
		elif size.x >= ROOM_FOR_SMALL_ICON:
			var small := Vector2(UiArt.ICON_SIZE)
			draw_texture_rect(_icon, Rect2(Vector2(size.x - small.x - 4.0, 5.0), small), false)
		# A word may need smaller letters than a number.
		var room := size.x - x - 4.0 - (
			UiArt.ICON_SIZE.x + 4.0 if size.x < ROOM_FOR_ICON and size.x >= ROOM_FOR_SMALL_ICON else 0.0)
		var scale := 3.0
		while scale > 1.5 and _value.to_int() == 0 and UiArt.text_width(_value, scale) > room:
			scale -= 0.5
		UiArt.draw_text(self, _value, Vector2(x, 27.0), UiArt.TEXT, scale)
		if _note != "":
			UiArt.draw_text(self, _note, Vector2(x, 43.0), UiArt.TEXT_DIM, 1.5)
		UiArt.draw_text(
			self, title, Vector2(7.0, 62.0), UiArt.GOLD, 2.0 if size.x >= ROOM_FOR_SMALL_ICON else 1.5)
		if what != null:
			var steps := what.steps.size()
			for i: int in range(steps):
				var lamp := Rect2(size.x - 5.0 - (steps - i) * 9.0, 53.0, 8.0, 8.0)
				draw_rect(lamp, UiArt.OUTLINE)
				draw_rect(
					lamp.grow(-1.0), UiArt.GOLD if i < level else UiArt.METAL_LIGHT.darkened(0.45))
		if _done >= 0.0:
			var time := "%ds" % _left
			var width := UiArt.text_width(time, 1.5)
			UiArt.draw_bar(self, Rect2(6.0, 66.0, size.x - width - 18.0, 10.0), _done, UiArt.GOLD)
			UiArt.draw_text(self, time, Vector2(size.x - width - 7.0, 76.0), UiArt.TEXT, 1.5)
		elif _gain != "":
			UiArt.draw_text(self, _gain, Vector2(7.0, 76.0),
				UiArt.GREEN if _gain.begins_with("+") else UiArt.RED, 1.5)


var tiles: Array[Tile] = []
var _text: Label = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i: int in range(MOST):
		var tile := Tile.new()
		add_child(tile)
		tiles.append(tile)
	_text = UiArt.label("", UiArt.TEXT_DIM, 1.5)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.clip_text = true
	_text.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	add_child(_text)


## Show what a building can do. jobs is what is being improved, as ImprovementData -> seconds left.
func show_building(building: Node3D, jobs: Dictionary) -> void:
	var data: BuildingData = building.get_meta("building_data")
	_show(_stats_of_building(building), data.description, building, jobs)


## Show what a unit can do. work_time is how long it gathers for a batch, if it does.
func show_unit(unit: PlayerUnit, work_time: float) -> void:
	_show(_stats_of_unit(unit, work_time), unit.data.description)


## The text is only there if the tiles leave room for it.
func _show(
	stats: Array[Dictionary], text: String, building: Node3D = null, jobs: Dictionary = {}
) -> void:
	stats = stats.slice(0, MOST)
	var count := maxi(stats.size(), 1)
	var width := floorf((size.x - GAP * (count - 1)) / count)
	_text.visible = count < 3
	if _text.visible:
		width = WIDEST
		_text.text = text
		_text.position = Vector2(count * (width + GAP) + 8.0, 0.0)
		_text.size = Vector2(size.x - _text.position.x - 4.0, HEIGHT)
	for i: int in range(MOST):
		tiles[i].visible = i < stats.size()
		if tiles[i].visible:
			tiles[i].position = Vector2(i * (width + GAP), 0.0)
			tiles[i].size = Vector2(width, HEIGHT)
			tiles[i].show_stat(stats[i], building, jobs)


# ---------------------------------------------------------------------------
# What there is to show
# ---------------------------------------------------------------------------
# Each is a title, an icon and a value, and if there are any a note, the gain over a new one in
# percent, the improvement that changes it, and what it means.

## What each kind of armor means besides, in the order of ArmorAbility.Kind.
const ARMOR_HELP: Array[String] = [
	" Light bodies squeeze past others, and hold nobody up.",
	" Medium bodies hold their ground, and a few locals with it.",
	" Heavy bodies are a barrier that crowds go around.",
	"",
]


static func _stats_of_building(building: Node3D) -> Array[Dictionary]:
	var data: BuildingData = building.get_meta("building_data")
	var attack := Improvements.attack_of(building)
	# What research and policies give counts too.
	var force := Progress.factor(StatBonus.Stat.TOWER_DAMAGE)
	var result: Array[Dictionary] = []
	if attack != null:
		result = _stats_of_attack(attack, attack.damage * force, AttackAbility.of(data), 1,
			StatBonus.Stat.TOWER_DAMAGE)
		result[0].what = _improving(data, func(step: ImprovementStep) -> bool: return step.damage_factor != 1.0)
		result[1].what = _improving(data, func(step: ImprovementStep) -> bool: return step.speed_factor != 1.0)
		if result[1].what != null:
			result[1].title = result[1].what.display_name
		result[2].what = _improving(data, func(step: ImprovementStep) -> bool: return step.reach_factor != 1.0)
		var fire := _improving(data, func(step: ImprovementStep) -> bool: return step.ignites > 0.0)
		if fire != null:
			result.append({
				"title": "Fire", "icon": "incendiaries", "value": "%d%%" % roundi(attack.ignites * 100.0),
				"note": "of hits", "what": fire,
			})
	result.append_array(_other_stats(data.abilities, data.abilities, false))
	var stomp := StompAbility.of(data)
	if stomp != null:
		result.append({
			"title": "Stomp", "icon": "blast", "value": UiArt.number(stomp.damage * force),
			"note": "in %ss" % UiArt.number(stomp.interval),
			"help": "Hurts all locals around its feet, once in so many seconds.",
		})
	return result


static func _stats_of_unit(unit: PlayerUnit, work_time: float) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var plain: AttackAbility = _find(unit.data.abilities, AttackAbility)
	if unit.weapon != null:
		result = _stats_of_attack(
			unit.attack(), unit.weapon.damage(), plain if plain != null else unit.attack(),
			1 if unit.squad == null else unit.squad.members.size(), StatBonus.Stat.UNIT_DAMAGE)
		if not unit.attack().is_ranged() and not unit.attack().is_sweep():
			result.remove_at(2)   # hand to hand
	result.append_array(_other_stats(
		Progress.parts_of(unit.data), unit.data.abilities, BuildGrid.has_stand(unit)))
	var gather: GatherAbility = _find(unit.data.abilities, GatherAbility)
	if gather != null:
		result.append({
			"title": "Load", "icon": gather.resource, "value": str(gather.batch),
			"note": "in %ss" % UiArt.number(work_time),
			"help": "How much %s it gathers before it brings that back, and how long that takes." % (
				Economy.display_name(gather.resource).to_lower()),
		})
	return result


## Damage, attacks a second and range, in this order.
static func _stats_of_attack(
	attack: AttackAbility, damage: float, plain: AttackAbility, members: int, stat: StatBonus.Stat
) -> Array[Dictionary]:
	var per_second := 1.0 / attack.interval
	var note := ""
	if attack.is_sweep():
		note = "in front"
	elif members > 1:
		note = "x %d" % members
	elif attack.splash > 0.0:
		note = "area %s" % UiArt.number(attack.splash)
	var sources := Progress.sources_of(stat)
	return [
		{
			"title": "Damage", "icon": "heavy_shot", "value": UiArt.number(damage), "note": note,
			"gain": _gain(damage, plain.damage),
			"help": "What a hit does%s, less the armor of who is hit against that.%s%s" % [
				"" if attack.types.is_empty() else ", as %s damage" % ArmorAbility.describe(attack.types),
				" It hits everybody in front at once." if attack.is_sweep()
				else " Each of the squad hits by itself." if members > 1
				else " Those around who is hit get less, the further away and the more of them there are."
				if attack.fades()
				else " It also hurts everybody close to who is hit." if attack.splash > 0.0 else "",
				"" if sources.is_empty() else " Counted in: %s." % ", ".join(sources),
			],
		}, {
			"title": "Attacks", "icon": "fast_shot",
			"value": str(snappedf(per_second, 0.1 if per_second >= 1.0 else 0.01)).trim_suffix(".0"),
			"note": "per sec", "gain": _gain(plain.interval, attack.interval),
			"help": "How often it attacks.",
		}, {
			"title": "Range", "icon": "far_shot", "value": UiArt.number(attack.reach),
			"note": "full %s" % UiArt.number(attack.full_reach) if attack.weakens()
			else "" if attack.least_reach == 0.0 else "from %s" % UiArt.number(attack.least_reach),
			"gain": _gain(attack.reach, plain.reach),
			"help": "How many cells its attacks reach. From higher ground they reach further.%s" % (
				" It does all of its damage up to %s cells away, and less and less beyond, down to %d%%." % [
					UiArt.number(attack.full_reach), roundi(attack.far_share * 100.0)]
				if attack.weakens() else ""),
		},
	]


## What there is besides an attack. plain is what the parts are without upgrades.
static func _other_stats(
	parts: Array[Ability], plain: Array[Ability], stands: bool
) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var move: MoveAbility = _find(parts, MoveAbility)
	if move != null:
		var before: MoveAbility = _find(plain, MoveAbility)
		result.append({
			"title": "Speed", "icon": "boots", "value": UiArt.number(move.speed),
			"gain": 0 if before == null else _gain(move.speed, before.speed),
			"help": "How many cells it walks in a second on open ground.",
		})
	var armor: ArmorAbility = _find(parts, ArmorAbility)
	if armor != null and armor.kind != ArmorAbility.Kind.BUILDING:
		result.append({
			"title": "Armor", "icon": "plate", "value": ArmorAbility.KIND_NAMES[armor.kind],
			"note": "" if armor.standing == 0.0 or stands else "+%d%% still" % roundi(
				armor.standing * 100.0),
			"help": "It takes %s.%s%s" % [
				armor.summary(stands), ARMOR_HELP[armor.kind],
				"" if armor.standing == 0.0 else " It has more while it stands and closes the way."],
		})
	var mend: MendAbility = _find(parts, MendAbility)
	if mend != null:
		var before: MendAbility = _find(plain, MendAbility)
		result.append({
			"title": "Heals", "icon": "heart", "value": UiArt.number(mend.amount),
			"note": "in %ss" % UiArt.number(mend.interval),
			"gain": 0 if before == null else _gain(mend.amount, before.amount),
			"help": "How much health it gives back to those around it, once in so many seconds.",
		})
	var burst: BurstAbility = _find(parts, BurstAbility)
	if burst != null:
		var before: BurstAbility = _find(plain, BurstAbility)
		result.append({
			"title": "Burst", "icon": "blast",
			"value": UiArt.number(burst.damage * Progress.factor(StatBonus.Stat.UNIT_DAMAGE)),
			"note": "area %s" % UiArt.number(burst.radius),
			"gain": 0 if before == null else _gain(burst.damage, before.damage),
			"help": "What it does to those around it when it blows up.",
		})
	return result


static func _find(parts: Array[Ability], kind: Script) -> Ability:
	for ability: Ability in parts:
		if is_instance_of(ability, kind):
			return ability
	return null


static func _gain(now: float, before: float) -> int:
	return roundi((now / before - 1.0) * 100.0)


## The improvement of a type with a step that changes something, or null.
static func _improving(data: BuildingData, changes: Callable) -> ImprovementData:
	for what: ImprovementData in data.improvements:
		if what.steps.any(changes):
			return what
	return null
