## StatTiles — what a unit, a tower or a walking building can do: a tile each for damage, range and
## so on, with an icon, a large number and how much of that comes from upgrades. For a tower, lamps
## show the levels and a bar what is being worked on. The HUD shows it for one selected thing.
class_name StatTiles
extends Control

const HEIGHT: float = 80.0
const GAP: float = 4.0
const MOST: int = 7
## They are never wider than this.
const WIDEST: float = 132.0
## Narrower ones have a small icon, or none, and smaller letters.
const ROOM_FOR_ICON: float = 120.0
const ROOM_FOR_SMALL_ICON: float = 90.0


## One of the tiles.
class Tile extends Control:
	var title: String = ""
	## More about the number for its Tip: rows of facts, and a sentence if they need one.
	var rows: Array = []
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
		rows = stat.get("rows", [])
		what = stat.get("what")
		for other: ImprovementData in stat.get("whats", []):
			if jobs.has(other):
				what = other   # it is taking the place of the one there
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
		UiArt.draw_bevel(self, rect, UiArt.TRACE, UiArt.TRACE)
		var x := 7.0
		if size.x >= ROOM_FOR_ICON:
			draw_texture(_icon, Vector2(3.0, 3.0))
			x = _icon.get_width() + 9.0
		elif size.x >= ROOM_FOR_SMALL_ICON:
			var small := Vector2(UiArt.ICON_SIZE)
			draw_texture_rect(_icon, Rect2(Vector2(size.x - small.x - 4.0, 5.0), small), false)
		# What doesn't fit gets smaller letters.
		var room := size.x - x - 4.0 - (
			UiArt.ICON_SIZE.x + 4.0 if size.x < ROOM_FOR_ICON and size.x >= ROOM_FOR_SMALL_ICON else 0.0)
		var scale := 3.0
		while scale > 1.5 and UiArt.text_width(_value, scale) > room:
			scale -= 0.5
		UiArt.draw_text(self, _value, Vector2(x, 27.0), UiArt.TEXT, scale)
		if _note != "":
			var letters := 1.5 if UiArt.text_width(_note, 1.5) <= size.x - x - 3.0 else 1.25
			UiArt.draw_text(self, _note, Vector2(x, 43.0), UiArt.TEXT_DIM, letters)
		UiArt.draw_text(
			self, title, Vector2(7.0, 62.0), UiArt.INK, 2.0 if size.x >= ROOM_FOR_SMALL_ICON else 1.5)
		if what != null:
			var steps := what.steps.size()
			for i: int in range(steps):
				var lamp := Rect2(size.x - 5.0 - (steps - i) * 9.0, 53.0, 8.0, 8.0)
				UiArt.draw_lamp(self, lamp, i < level)
		if _done >= 0.0:
			var time := "%ds" % _left
			var width := UiArt.text_width(time, 1.5)
			UiArt.draw_bar(self, Rect2(6.0, 66.0, size.x - width - 18.0, 10.0), _done, UiArt.INK)
			UiArt.draw_text(self, time, Vector2(size.x - width - 7.0, 76.0), UiArt.TEXT, 1.5)
		elif _gain != "":
			UiArt.draw_text(self, _gain, Vector2(7.0, 76.0),
				UiArt.GREEN if _gain.begins_with("+") else UiArt.RED, 1.5)


var tiles: Array[Tile] = []
## Set by the HUD.
var tower_system: TowerSystem = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i: int in range(MOST):
		var tile := Tile.new()
		add_child(tile)
		tiles.append(tile)


## Show what a building can do. jobs is what is being improved, as ImprovementData -> seconds left.
func show_building(building: Node3D, jobs: Dictionary) -> void:
	_show(_with_doctrines(_stats_of_building(building), building), building, jobs)


## Show what a unit can do. work_time is how long it gathers for a batch, if it does.
func show_unit(unit: PlayerUnit, work_time: float) -> void:
	_show(_with_doctrines(_stats_of_unit(unit, work_time), unit))


## With a tile for the doctrines and modifiers that touch it, if any do.
func _with_doctrines(stats: Array[Dictionary], thing: Variant) -> Array[Dictionary]:
	var rows := DoctrineFacts.rows_of(thing, tower_system)
	if rows.is_empty():
		return stats
	var data: EntityData = thing.data if thing is PlayerUnit else thing.get_meta("building_data")
	var result := stats.slice(0, MOST - 1)
	result.append({
		"title": "Doctrines", "icon": "government",
		"value": str(DoctrineFacts.touching(data).size()), "rows": rows,
	})
	return result


func _show(stats: Array[Dictionary], building: Node3D = null, jobs: Dictionary = {}) -> void:
	stats = stats.slice(0, MOST)
	var count := maxi(stats.size(), 1)
	var width := minf(floorf((size.x - GAP * (count - 1)) / count), WIDEST)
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
# percent, the improvement that changes it, and more about it for its Tip.

## What each kind of armor means besides, in the order of ArmorAbility.Kind.
const ARMOR_HELP: Array[String] = [
	"Slips past others.", "Holds a few locals up.", "Crowds go around it.", ""]


func _stats_of_building(building: Node3D) -> Array[Dictionary]:
	var data: BuildingData = building.get_meta("building_data")
	var attack := Improvements.attack_of(building)
	# What research and policies give counts too.
	var force := Progress.factor(StatBonus.Stat.TOWER_DAMAGE)
	var result: Array[Dictionary] = []
	if attack != null:
		var weapon := tower_system.weapon_of(building)
		result = _stats_of_attack(
			attack, weapon.damage() if weapon != null else attack.damage * force,
			data.find_part(AttackAbility), 1, StatBonus.Stat.TOWER_DAMAGE,
			weapon.haste if weapon != null else 1.0)
		result[0].what = _improving(data, func(step: ImprovementStep) -> bool: return step.damage_factor != 1.0)
		result[1].what = _improving(data, func(step: ImprovementStep) -> bool: return step.speed_factor != 1.0)
		if result[1].what != null:
			result[1].title = result[1].what.display_name
		result[2].what = _improving(data, func(step: ImprovementStep) -> bool: return step.reach_factor != 1.0)
		var element := _element_stat(building, data)
		if not element.is_empty():
			result.append(element)
	result.append_array(_other_stats(Progress.parts_of(data), data.abilities, false))
	_add_ways(result, attack != null, Facts.other_ways(Progress.parts_of(data), force))
	return result


## The element that a tower has, or that is being put in, if it can have one.
static func _element_stat(building: Node3D, data: BuildingData) -> Dictionary:
	var can_have := data.improvements.filter(func(what: ImprovementData) -> bool:
		return what.steps[0].element != null)
	if can_have.is_empty():
		return {}
	var has := can_have.filter(func(what: ImprovementData) -> bool:
		return Improvements.level_of(building, what) > 0)
	if has.is_empty():
		return {
			"title": "Element", "icon": "elements", "value": "-", "whats": can_have,
			"help": "It can have one of %s." % ", ".join(can_have.map(
				func(what: ImprovementData) -> String: return what.display_name.to_lower())),
		}
	var element: Element = has[0].steps[0].element
	var rows: Array = []
	for line: String in element.lines():
		rows.append([Tip.Fact.new("", line, UiArt.GREEN)])
	return {
		"title": "Element", "icon": has[0].icon, "value": element.display_name, "what": has[0],
		"whats": can_have, "rows": rows,
	}


static func _stats_of_unit(unit: PlayerUnit, work_time: float) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var plain: AttackAbility = _find(unit.data.abilities, AttackAbility)
	if unit.weapon != null:
		result = _stats_of_attack(
			unit.attack(), unit.weapon.damage(), plain if plain != null else unit.attack(),
			1 if unit.squad == null else unit.squad.members.size(), StatBonus.Stat.UNIT_DAMAGE,
			unit.weapon.haste)
		if not unit.attack().is_ranged() and not unit.attack().is_sweep():
			result.remove_at(2)   # hand to hand
	result.append_array(_other_stats(
		Progress.parts_of(unit.data), unit.data.abilities, BuildGrid.has_stand(unit)))
	_add_ways(result, unit.weapon != null, Facts.other_ways(
		Progress.parts_of(unit.data), Progress.factor(StatBonus.Stat.UNIT_DAMAGE)))
	var gather: GatherAbility = GatherAbility.of(unit.data)
	if gather != null:
		result.append({
			"title": "Load", "icon": gather.resource, "value": str(gather.batch),
			"note": "in %ss" % UiArt.number(work_time),
			"help": "%s for each trip." % Economy.display_name(gather.resource),
		})
	return result


## Damage has one tile, for the way that is used the most: the attack, or else the first of the others.
## The rest are in its tooltip.
static func _add_ways(stats: Array[Dictionary], has_attack: bool, ways: Array[Array]) -> void:
	if ways.is_empty():
		return
	if not has_attack:
		var main: Array = ways.pop_front()
		stats.push_front({
			"title": "Damage", "icon": "blast", "value": Facts.damage_text(main[1]),
			"rows": [Facts.matches_of(main[3])], "help": "%s, %s." % [main[0], main[2]],
		})
	for way: Array in ways:
		var note := Tip.Fact.new("", way[2], UiArt.TEXT_DIM)
		note.is_small = true
		stats[0].rows.append([
			Tip.Fact.new("blast", "%s %s" % [way[0], Facts.damage_text(way[1])], UiArt.INK), note])
		stats[0].rows.append(Facts.matches_of(way[3]))


## Damage, attacks a second and range, in this order.
static func _stats_of_attack(
	attack: AttackAbility, damage: float, plain: AttackAbility, members: int, stat: StatBonus.Stat,
	haste: float = 1.0
) -> Array[Dictionary]:
	var per_second := haste / attack.mean_interval()
	var note := ""
	if attack.is_sweep():
		note = "in front"
	elif members > 1:
		note = "x %d" % members
	elif attack.salvo > 1 and attack.rounds > 0:
		note = "x %d" % attack.salvo
	elif attack.splash > 0.0:
		note = "area %s" % UiArt.number(attack.splash)
	return [
		{
			"title": "Damage", "icon": "heavy_shot", "value": Facts.damage_text(damage), "note": note,
			"gain": _gain(damage, plain.damage),
			"rows": _damage_rows(attack, stat),
			"help": "Hits everybody in front." if attack.is_sweep()
			else "" if attack.splash == 0.0 else "Hits everybody close to the target.",
		}, {
			"title": "Attacks", "icon": "fast_shot",
			"value": str(snappedf(per_second, 0.1 if per_second >= 1.0 else 0.01)).trim_suffix(".0"),
			"note": "per sec", "gain": _gain(plain.mean_interval() * haste, attack.mean_interval()),
		}, {
			"title": "Range", "icon": "far_shot", "value": UiArt.number(attack.reach),
			"note": "full %s" % UiArt.number(attack.full_reach) if attack.weakens()
			else "" if attack.least_reach == 0.0 else "from %s" % UiArt.number(attack.least_reach),
			"gain": _gain(attack.reach, plain.reach),
			"rows": _range_rows(attack),
			"help": "Further from high ground.",
		},
	]


## What is left of the damage at the end of the range, and how well it aims.
static func _range_rows(attack: AttackAbility) -> Array:
	var rows: Array = []
	if attack.weakens():
		rows.append([Tip.Fact.new("heavy_shot", "%d%% at full range" % roundi(
			attack.far_share * 100.0), UiArt.RED)])
	if attack.may_miss():
		rows.append([Tip.Fact.new("aim", "%d%% hit, %d%% at full range" % [
			roundi(attack.accuracy * 100.0), roundi(attack.far_accuracy * 100.0)], UiArt.INK)])
	if attack.strays > 0.0:
		rows.append([Tip.Fact.new("aim", "lands up to %s off" % UiArt.number(attack.strays),
			UiArt.RED)])
	return rows


## What the damage is good and bad against, and what is counted in.
static func _damage_rows(attack: AttackAbility, stat: StatBonus.Stat) -> Array:
	var rows: Array = Facts.matches_of_attack(attack)
	for source: String in Progress.sources_of(stat):
		rows.append([Tip.Fact.new("", source, UiArt.RED if "-" in source else UiArt.GREEN)])
	return rows


## Green for the types of damage that it withstands, and red for those that hurt it more.
static func _armor_rows(armor: ArmorAbility, stands: bool) -> Array:
	var rows: Array = []
	for type: int in range(ArmorAbility.DAMAGE_NAMES.size()):
		var share := roundi(armor.share_against(type, stands) * 100.0)
		if share != 0:
			rows.append([Tip.Fact.new("", "%+d%% against %s" % [
				share, ArmorAbility.DAMAGE_NAMES[type].replace("ballistic", "shots")],
				UiArt.GREEN if share > 0 else UiArt.RED)])
	return rows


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
		})
	var armor: ArmorAbility = _find(parts, ArmorAbility)
	if armor != null and armor.kind != ArmorAbility.Kind.BUILDING:
		result.append({
			"title": "Armor", "icon": "plate", "value": ArmorAbility.KIND_NAMES[armor.kind],
			"note": "" if armor.standing == 0.0 or stands else "+%d%% still" % roundi(
				armor.standing * 100.0),
			"rows": _armor_rows(armor, stands), "help": ARMOR_HELP[armor.kind],
		})
	var mend: MendAbility = _find(parts, MendAbility)
	if mend != null:
		var before: MendAbility = _find(plain, MendAbility)
		result.append({
			"title": "Heals", "icon": "heart", "value": UiArt.number(mend.amount),
			"note": "in %ss" % UiArt.number(mend.interval),
			"gain": 0 if before == null else _gain(mend.amount, before.amount),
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
