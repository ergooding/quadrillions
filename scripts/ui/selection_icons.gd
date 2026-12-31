## SelectionIcons — what is selected as rows of icons, each with its health. Those of the type
## that leads have a gold frame. If there are too many, each type becomes one icon with a number.
## The HUD shows it for groups and passes on what is clicked.
class_name SelectionIcons
extends Control

## An icon was clicked: everything it stands for, and whether Shift was held.
signal picked(things: Array, with_shift: bool)

const CELL := Vector2(58.0, 50.0)
const GAP: float = 2.0
const COLUMNS: int = 8
const ROWS: int = 2


## One icon.
class Cell extends BaseButton:
	var things: Array = []
	var is_stack: bool = false
	var leads: bool = false
	var health: float = 1.0
	var is_site: bool = false
	## For each improvement of a building, how far it is and how far it can go.
	var levels: Array[Vector2i] = []
	## The color of the lamps, for each of them.
	var lamp_colors: PackedColorArray = []
	var _shown: Array = []
	var _picture: Texture2D = null

	func _init() -> void:
		focus_mode = Control.FOCUS_NONE
		texture_filter = UiArt.FILTER
		size = CELL
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	static func data_of(thing: Variant) -> Resource:
		return thing.get_meta("building_data") if thing is Node3D else thing.data

	func show_things(what: Array, stacked: bool, leading: bool, progress: Callable) -> void:
		things = what
		is_stack = stacked
		leads = leading
		var first: Variant = things[0]
		is_site = first is Node3D and BuildGrid.is_site(first)
		var sum := 0.0
		for thing: Variant in things:
			sum += progress.call(thing)
		health = sum / things.size()
		levels.clear()
		lamp_colors.clear()
		var slots: Dictionary = {}   # those that share one have one lamp, by its place in levels
		if first is Node3D and not is_site:
			for each: ImprovementData in (data_of(first) as BuildingData).improvements:
				var level := Vector2i(
					each.shown_level(Improvements.level_of(first, each)), each.shown_levels())
				var element := each.steps[0].element
				if each.slot != "" and slots.has(each.slot):
					if level.x > 0:
						levels[slots[each.slot]] = level
						lamp_colors[slots[each.slot]] = element.color if element != null else UiArt.GOLD
					continue
				slots[each.slot] = levels.size()
				levels.append(level)
				lamp_colors.append(element.color if element != null else UiArt.GOLD)
			if levels.all(func(level: Vector2i) -> bool: return level.x == 0):
				levels.clear()
		var data := data_of(first) as EntityData
		_picture = UiArt.icon(data.id, data.color)
		# The picture of a type can still be on its way.
		var now := [_picture, things.size(), leads, is_stack, is_site, snappedf(health, 0.02), levels.duplicate(),
			lamp_colors.duplicate()]
		if now != _shown:
			_shown = now
			queue_redraw()

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		draw_rect(rect, UiArt.OUTLINE)
		draw_rect(rect.grow(-1.0), UiArt.METAL_DARK)
		draw_texture(
			_picture, Vector2(3.0, 3.0),
			Color.WHITE if leads or is_hovered() else Color(0.62, 0.62, 0.64))
		var bar := Rect2(3.0, size.y - 9.0, size.x - 6.0, 7.0)
		draw_rect(bar, UiArt.OUTLINE)
		var color_of_bar := UiArt.GOLD if is_site else UiArt.health_color(health)
		var filled := Vector2(maxf(roundf((bar.size.x - 2.0) * health), 1.0), bar.size.y - 2.0)
		draw_rect(Rect2(bar.position + Vector2.ONE, filled), color_of_bar)
		# A column of small lamps for each improvement.
		for i: int in range(levels.size()):
			for step: int in range(levels[i].y):
				var lamp := Rect2(
					size.x - 4.0 - (levels.size() - i) * 6.0, bar.position.y - 7.0 - step * 6.0, 5.0, 5.0)
				draw_rect(lamp, UiArt.OUTLINE)
				draw_rect(
					lamp.grow(-1.0), lamp_colors[i] if step < levels[i].x else UiArt.METAL_LIGHT.darkened(0.45))
		if is_stack:
			var text := "%d" % things.size()
			UiArt.draw_text(self, text, Vector2(6.0, 21.0), UiArt.TEXT)
		if leads:
			UiArt.draw_bevel(self, rect, UiArt.GOLD, UiArt.GOLD, 2.0)
		elif is_hovered():
			UiArt.draw_bevel(self, rect, UiArt.BRASS_LIGHT, UiArt.BRASS_LIGHT, 1.0)


var cells: Array[Cell] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i: int in range(COLUMNS * ROWS):
		var cell := Cell.new()
		cell.position = Vector2(i % COLUMNS, i / COLUMNS) * (CELL + Vector2.ONE * GAP)
		cell.visible = false
		cell.pressed.connect(func() -> void:
			picked.emit(cell.things, Input.is_key_pressed(KEY_SHIFT)))
		add_child(cell)
		cells.append(cell)


## Show groups of things of the same type. progress returns the health of a thing as a
## fraction, or how far a site is.
func show_types(types: Array[Array], leading: int, progress: Callable) -> void:
	var total := 0
	for type: Array in types:
		total += type.size()
	var is_stacked := total > cells.size()
	var used := 0
	for i: int in range(types.size()):
		var icons: Array = [types[i]] if is_stacked else types[i].map(
			func(thing: Variant) -> Array: return [thing])
		for things: Array in icons:
			if used < cells.size():
				cells[used].show_things(things, is_stacked, i == leading, progress)
				cells[used].visible = true
				used += 1
	for i: int in range(used, cells.size()):
		cells[i].visible = false
