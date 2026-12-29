## StatTiles — how a tower fights: a tile each for damage, speed, range and fire, with an icon, a
## large number, how far it is upgraded and what is being worked on. The HUD shows it for a
## selected building with improvements.
class_name StatTiles
extends Control

const HEIGHT: float = 88.0
const GAP: float = 4.0
const MOST: int = 4


## One of the tiles.
class Tile extends Control:
	var title: String = ""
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
		what = stat.what
		level = 0 if what == null else Improvements.level_of(building, what)
		_icon = UiArt.icon(stat.icon)
		_value = stat.value
		_note = stat.note
		_gain = "" if stat.gain == 0 else "%+d%%" % stat.gain
		_done = -1.0
		if what != null and jobs.has(what):
			_done = 1.0 - jobs[what] / what.steps[level].time
			_left = ceili(jobs[what])
		var now := [title, what, level, _value, _note, _gain, snappedf(_done, 0.01), _left, size]
		if now != _shown:
			_shown = now
			queue_redraw()

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		draw_rect(rect, UiArt.OUTLINE)
		draw_rect(rect.grow(-1.0), UiArt.METAL_DARK)
		UiArt.draw_bevel(self, rect.grow(-1.0), UiArt.METAL, UiArt.OUTLINE)
		draw_texture(_icon, Vector2(3.0, 3.0))
		var x := _icon.get_width() + 9.0
		UiArt.draw_text(self, _value, Vector2(x, 26.0), UiArt.TEXT, 3.0)
		if _note != "":
			UiArt.draw_text(self, _note, Vector2(x, 44.0), UiArt.TEXT_DIM, 1.5)
		UiArt.draw_text(self, title, Vector2(7.0, 64.0), UiArt.GOLD)
		if what != null:
			var steps := what.steps.size()
			for i: int in range(steps):
				var lamp := Rect2(size.x - 5.0 - (steps - i) * 9.0, 54.0, 8.0, 8.0)
				draw_rect(lamp, UiArt.OUTLINE)
				draw_rect(
					lamp.grow(-1.0), UiArt.GOLD if i < level else UiArt.METAL_LIGHT.darkened(0.45))
		if _done >= 0.0:
			var time := "%ds" % _left
			var width := UiArt.text_width(time, 1.5)
			UiArt.draw_bar(self, Rect2(6.0, 71.0, size.x - width - 18.0, 11.0), _done, UiArt.GOLD)
			UiArt.draw_text(self, time, Vector2(size.x - width - 7.0, 82.0), UiArt.TEXT, 1.5)
		elif _gain != "":
			UiArt.draw_text(self, _gain, Vector2(7.0, 82.0), UiArt.GREEN, 1.5)


var tiles: Array[Tile] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i: int in range(MOST):
		var tile := Tile.new()
		add_child(tile)
		tiles.append(tile)


## Show how a building fights. jobs is what is being improved, as ImprovementData -> seconds left.
func show_building(building: Node3D, jobs: Dictionary) -> void:
	var stats := _stats_of(building)
	var width := floorf((size.x - GAP * (stats.size() - 1)) / stats.size())
	for i: int in range(MOST):
		tiles[i].visible = i < stats.size()
		if tiles[i].visible:
			tiles[i].position = Vector2(i * (width + GAP), 0.0)
			tiles[i].size = Vector2(width, HEIGHT)
			tiles[i].show_stat(stats[i], building, jobs)


## The title, icon, value, note, gain over a new tower in percent, and improvement of each.
static func _stats_of(building: Node3D) -> Array[Dictionary]:
	var data: BuildingData = building.get_meta("building_data")
	var attack := Improvements.attack_of(building)
	var plain := AttackAbility.of(data)
	var per_second := 1.0 / attack.interval
	# What research and policies give counts too.
	var damage := attack.damage * Progress.factor(StatBonus.Stat.TOWER_DAMAGE)
	var result: Array[Dictionary] = [
		{
			"title": "Damage", "icon": "heavy_shot", "value": UiArt.number(damage),
			"note": "" if attack.splash == 0.0 else "area %s" % UiArt.number(attack.splash),
			"gain": _gain(damage, plain.damage),
			"what": _improving(data, func(step: ImprovementStep) -> bool: return step.damage_factor != 1.0),
		}, {
			"title": "Speed", "icon": "fast_shot",
			"value": str(snappedf(per_second, 0.1 if per_second >= 1.0 else 0.01)).trim_suffix(".0"),
			"note": "a second", "gain": _gain(plain.interval, attack.interval),
			"what": _improving(data, func(step: ImprovementStep) -> bool: return step.speed_factor != 1.0),
		}, {
			"title": "Range", "icon": "far_shot", "value": UiArt.number(attack.reach),
			"note": "" if attack.least_reach == 0.0 else "from %s" % UiArt.number(attack.least_reach),
			"gain": _gain(attack.reach, plain.reach),
			"what": _improving(data, func(step: ImprovementStep) -> bool: return step.reach_factor != 1.0),
		},
	]
	var fire := _improving(data, func(step: ImprovementStep) -> bool: return step.ignites > 0.0)
	if fire != null or attack.ignites > 0.0:
		result.append({
			"title": "Fire", "icon": "incendiaries", "value": "%d%%" % roundi(attack.ignites * 100.0),
			"note": "of hits", "gain": 0, "what": fire,
		})
	return result


static func _gain(now: float, before: float) -> int:
	return roundi((now / before - 1.0) * 100.0)


## The improvement of a type with a step that changes something, or null.
static func _improving(data: BuildingData, changes: Callable) -> ImprovementData:
	for what: ImprovementData in data.improvements:
		if what.steps.any(changes):
			return what
	return null
