## UiArt — colors, fonts, icons and frames for the interface.
## Everything is drawn in code as chunky pixel art: one drawn pixel covers
## PIXEL x PIXEL interface units.
class_name UiArt
extends RefCounted

const PIXEL: int = 2

const TEXT := Color(0.86, 0.88, 0.80)
const TEXT_DIM := Color(0.56, 0.60, 0.54)
const GOLD := Color(1.0, 0.82, 0.30)
const GREEN := Color(0.36, 0.90, 0.32)
const YELLOW := Color(0.95, 0.85, 0.25)
const RED := Color(0.95, 0.27, 0.20)
const SCREEN := Color(0.035, 0.05, 0.045)

const METAL := Color(0.27, 0.265, 0.255)
const METAL_LIGHT := Color(0.52, 0.50, 0.46)
const METAL_DARK := Color(0.115, 0.11, 0.105)
const BRASS := Color(0.62, 0.45, 0.18)
const BRASS_LIGHT := Color(0.90, 0.72, 0.36)
const BRASS_DARK := Color(0.30, 0.20, 0.08)
const OUTLINE := Color(0.02, 0.02, 0.02)

const ICON_SIZE := Vector2i(26, 22)

static var _fonts: Dictionary = {}     # scale -> FontFile
static var _icons: Dictionary = {}     # name -> ImageTexture
static var _metal: ImageTexture = null


static func font(scale: int = 2) -> FontFile:
	if not _fonts.has(scale):
		_fonts[scale] = PixelFont.build(scale)
	return _fonts[scale]


## A label in the interface font with a hard one-pixel shadow.
static func label(text: String = "", color: Color = TEXT, scale: int = 2) -> Label:
	var result := Label.new()
	result.text = text
	style_label(result, color, scale)
	return result


## Give a label the interface font and shadow.
static func style_label(result: Label, color: Color, scale: int = 2) -> void:
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	result.add_theme_font_override("font", font(scale))
	result.add_theme_font_size_override("font_size", font(scale).fixed_size)
	result.add_theme_color_override("font_color", color)
	result.add_theme_color_override("font_shadow_color", OUTLINE)
	result.add_theme_constant_override("shadow_offset_x", scale)
	result.add_theme_constant_override("shadow_offset_y", scale)
	result.add_theme_constant_override("line_spacing", 2)


static func health_color(fraction: float) -> Color:
	if fraction > 0.6:
		return GREEN
	return YELLOW if fraction > 0.3 else RED


# ---------------------------------------------------------------------------
# Frames. Call these from a Control's _draw().
# ---------------------------------------------------------------------------

## Outline a rectangle with separate top-left and bottom-right colors.
static func draw_bevel(item: CanvasItem, rect: Rect2, light: Color, dark: Color) -> void:
	var p := float(PIXEL)
	item.draw_rect(Rect2(rect.position, Vector2(rect.size.x, p)), light)
	item.draw_rect(Rect2(rect.position, Vector2(p, rect.size.y)), light)
	item.draw_rect(Rect2(rect.position.x, rect.end.y - p, rect.size.x, p), dark)
	item.draw_rect(Rect2(rect.end.x - p, rect.position.y, p, rect.size.y), dark)


## A riveted metal plate with brass trim.
static func draw_plate(item: CanvasItem, rect: Rect2, rivets: bool = true) -> void:
	var p := float(PIXEL)
	item.draw_texture_rect(metal(), rect, true)
	draw_bevel(item, rect, OUTLINE, OUTLINE)
	draw_bevel(item, rect.grow(-p), METAL_LIGHT, METAL_DARK)
	draw_bevel(item, rect.grow(-p * 2.0), BRASS_LIGHT, BRASS_DARK)
	draw_bevel(item, rect.grow(-p * 3.0), BRASS, BRASS)
	draw_bevel(item, rect.grow(-p * 4.0), METAL_DARK, METAL_LIGHT)
	if not rivets:
		return
	for corner: Vector2 in [
		rect.position,
		Vector2(rect.end.x - p * 5.0, rect.position.y),
		Vector2(rect.position.x, rect.end.y - p * 5.0),
		rect.end - Vector2.ONE * p * 5.0,
	]:
		var stud := Rect2(corner, Vector2.ONE * p * 5.0)
		item.draw_rect(stud, OUTLINE)
		item.draw_rect(stud.grow(-p), BRASS)
		draw_bevel(item, stud.grow(-p), BRASS_LIGHT, BRASS_DARK)


## A dark screen sunk into a plate. rect is the visible screen itself; the rim
## is drawn around it.
static func draw_screen(item: CanvasItem, rect: Rect2) -> void:
	var p := float(PIXEL)
	draw_bevel(item, rect.grow(p * 2.0), METAL_DARK, METAL_LIGHT)
	draw_bevel(item, rect.grow(p), OUTLINE, OUTLINE)
	item.draw_rect(rect, SCREEN)


## A segmented health bar.
static func draw_health(item: CanvasItem, rect: Rect2, fraction: float) -> void:
	draw_bar(item, rect, fraction, health_color(fraction))


## A segmented bar.
static func draw_bar(item: CanvasItem, rect: Rect2, fraction: float, color: Color) -> void:
	var p := float(PIXEL)
	item.draw_rect(rect, OUTLINE)
	var inner := rect.grow(-p)
	item.draw_rect(inner, Color(0.12, 0.13, 0.12))
	var step := p * 4.0
	var filled := inner.size.x * clampf(fraction, 0.0, 1.0)
	var x := 0.0
	while x < filled:
		var width := minf(step - p, inner.size.x - x)
		item.draw_rect(Rect2(inner.position + Vector2(x, 0.0), Vector2(width, inner.size.y)), color)
		item.draw_rect(Rect2(inner.position + Vector2(x, 0.0), Vector2(width, p)), color.lightened(0.4))
		x += step


## Brushed, scuffed metal that tiles.
static func metal() -> ImageTexture:
	if _metal != null:
		return _metal
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var image := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y: int in range(64):
		var row := rng.randf_range(-0.02, 0.02)
		for x: int in range(64):
			var shade := row + rng.randf_range(-0.018, 0.018)
			image.set_pixel(x, y, METAL.lightened(shade) if shade > 0.0 else METAL.darkened(-shade * 2.0))
	for i: int in range(14):   # scratches
		var start := Vector2i(rng.randi_range(0, 63), rng.randi_range(0, 63))
		for step: int in range(rng.randi_range(3, 9)):
			var at := Vector2i((start.x + step) % 64, (start.y + step / 3) % 64)
			image.set_pixelv(at, image.get_pixelv(at).lightened(0.09))
	image.resize(64 * PIXEL, 64 * PIXEL, Image.INTERPOLATE_NEAREST)
	_metal = ImageTexture.create_from_image(image)
	return _metal


# ---------------------------------------------------------------------------
# Icons
# ---------------------------------------------------------------------------

## The picture for a command, building or unit id. A type without its own picture
## gets a block in its color.
static func icon(id: String, color: Color = Color.GRAY) -> ImageTexture:
	if not _icons.has(id):
		var image := Image.create(ICON_SIZE.x, ICON_SIZE.y, false, Image.FORMAT_RGBA8)
		_paint_icon(image, id, color)
		image.resize(ICON_SIZE.x * PIXEL, ICON_SIZE.y * PIXEL, Image.INTERPOLATE_NEAREST)
		_icons[id] = ImageTexture.create_from_image(image)
	return _icons[id]


static func _paint_icon(image: Image, id: String, color: Color) -> void:
	if IconArt.has(id):
		if id in IconArt.OUTSIDE:
			_paint_scenery(image)
		IconArt.paint(image, id)
		return
	match id:
		"stone_cutter", "forestry_station", "wall", "tower", "town_hall", "barracks", "juggernaut", "mauler", "spitter", "worker", "woodcutter":
			_paint_scenery(image)
	match id:
		"stone_cutter":
			var steel := Color(0.45, 0.50, 0.60)
			block(image, Rect2i(2, 9, 11, 10), steel)
			fill(image, Rect2i(5, 13, 4, 6), Color(0.06, 0.07, 0.09))
			block(image, Rect2i(3, 5, 3, 4), steel.darkened(0.2))
			block(image, Rect2i(12, 5, 8, 2), GOLD.darkened(0.15))   # drill arm
			block(image, Rect2i(17, 7, 3, 6), steel.lightened(0.25))
			fill(image, Rect2i(18, 13, 1, 2), Color(0.95, 0.95, 0.95))
			block(image, Rect2i(14, 15, 5, 4), Color(0.58, 0.60, 0.64))
			block(image, Rect2i(19, 13, 6, 6), Color(0.50, 0.52, 0.57))
		"forestry_station":
			var hull := Color(0.62, 0.42, 0.22)
			block(image, Rect2i(2, 10, 11, 9), hull)
			block(image, Rect2i(1, 8, 13, 2), hull.lightened(0.15))
			fill(image, Rect2i(5, 13, 4, 6), Color(0.08, 0.05, 0.03))
			for i: int in range(6):   # conifer
				fill(image, Rect2i(19 - i / 2, 2 + i * 2, 2 + (i / 2) * 2, 2), Color(0.16, 0.48, 0.38).darkened(i * 0.05))
			fill(image, Rect2i(19, 14, 2, 5), Color(0.33, 0.22, 0.14))
			block(image, Rect2i(13, 16, 5, 3), Color(0.72, 0.50, 0.28))
		"wall":
			var stone := Color(0.55, 0.55, 0.56)
			for x: int in [1, 7, 13, 19]:
				block(image, Rect2i(x, 5, 4, 4), stone)
			fill(image, Rect2i(1, 9, 24, 10), Color(0.24, 0.24, 0.25))
			for row: int in range(3):
				for column: int in range(-1, 4):
					var brick := Rect2i(1 + column * 7 + (row % 2) * 3, 9 + row * 3, 6, 2)
					block(image, brick.intersection(Rect2i(1, 9, 24, 10)), stone.darkened(row * 0.08))
		"tower":
			var stone := Color(0.60, 0.57, 0.54)
			block(image, Rect2i(9, 9, 9, 10), stone)
			block(image, Rect2i(7, 5, 13, 4), stone.lightened(0.06))
			for x: int in [7, 12, 17]:
				block(image, Rect2i(x, 3, 3, 2), stone.lightened(0.12))
			fill(image, Rect2i(13, 11, 1, 5), Color(0.05, 0.05, 0.05))
			fill(image, Rect2i(13, 0, 1, 4), Color(0.25, 0.18, 0.10))
			block(image, Rect2i(14, 0, 6, 3), Color(0.90, 0.17, 0.13))
		"town_hall":
			var stone := Color(0.80, 0.63, 0.25)
			block(image, Rect2i(4, 9, 18, 10), stone)
			block(image, Rect2i(2, 5, 5, 14), stone.lightened(0.08))
			block(image, Rect2i(19, 5, 5, 14), stone.lightened(0.08))
			block(image, Rect2i(9, 4, 8, 6), stone.lightened(0.15))
			fill(image, Rect2i(10, 13, 6, 6), Color(0.10, 0.07, 0.04))
			fill(image, Rect2i(12, 6, 2, 2), Color(0.12, 0.08, 0.04))
		"juggernaut":
			# A gun platform on four legs.
			var flesh := Color(0.66, 0.30, 0.36)
			for x: int in [4, 9, 15, 20]:
				block(image, Rect2i(x, 11, 2, 8), flesh.darkened(0.35))
			block(image, Rect2i(3, 6, 20, 7), flesh)
			block(image, Rect2i(8, 2, 9, 4), flesh.lightened(0.12))
			block(image, Rect2i(17, 3, 8, 2), Color(0.45, 0.47, 0.52))   # barrel
			fill(image, Rect2i(10, 3, 2, 2), Color(1.0, 0.45, 0.3))
			fill(image, Rect2i(12, 8, 1, 4), Color(0.2, 0.06, 0.08))   # stitches
			fill(image, Rect2i(10, 9, 5, 1), Color(0.2, 0.06, 0.08))
		"barracks":
			# A squat vat house with a glowing door.
			var hide := Color(0.46, 0.33, 0.60)
			block(image, Rect2i(2, 9, 22, 10), hide)
			block(image, Rect2i(4, 6, 18, 3), hide.lightened(0.12))
			for x: int in [4, 18]:   # vats on the roof
				block(image, Rect2i(x, 2, 4, 5), Color(0.55, 0.85, 0.25).darkened(0.2))
			fill(image, Rect2i(10, 12, 6, 7), Color(0.05, 0.08, 0.03))
			fill(image, Rect2i(11, 13, 4, 6), Color(0.55, 0.85, 0.25))
			fill(image, Rect2i(12, 14, 2, 5), Color(0.80, 1.0, 0.50))
			for x: int in [5, 20]:
				fill(image, Rect2i(x, 12, 1, 4), Color(0.12, 0.08, 0.16))
		"mauler":
			# Hunched shoulders and heavy fists.
			var flesh := Color(0.62, 0.36, 0.78)
			block(image, Rect2i(7, 5, 12, 9), flesh)
			block(image, Rect2i(10, 2, 6, 5), flesh.lightened(0.15))
			fill(image, Rect2i(11, 4, 1, 1), GOLD)
			fill(image, Rect2i(14, 4, 1, 1), GOLD)
			block(image, Rect2i(3, 6, 4, 8), flesh.darkened(0.12))
			block(image, Rect2i(19, 6, 4, 8), flesh.darkened(0.12))
			block(image, Rect2i(2, 13, 6, 5), flesh.lightened(0.08))
			block(image, Rect2i(18, 13, 6, 5), flesh.lightened(0.08))
			block(image, Rect2i(8, 14, 4, 5), flesh.darkened(0.25))
			block(image, Rect2i(14, 14, 4, 5), flesh.darkened(0.25))
			for i: int in range(4):   # stitches
				fill(image, Rect2i(11 + i, 8 + i, 1, 1), Color(0.12, 0.05, 0.12))
		"spitter":
			# A long throat, spitting to the right.
			var skin := Color(0.70, 0.80, 0.25)
			block(image, Rect2i(8, 6, 5, 9), skin.darkened(0.1))
			block(image, Rect2i(7, 2, 9, 5), skin)
			fill(image, Rect2i(14, 4, 2, 2), Color(0.15, 0.10, 0.05))
			fill(image, Rect2i(10, 3, 1, 1), Color(0.75, 0.10, 0.10))
			fill(image, Rect2i(8, 15, 1, 4), skin.darkened(0.35))
			fill(image, Rect2i(12, 15, 1, 4), skin.darkened(0.35))
			for at: Vector2i in [Vector2i(17, 4), Vector2i(20, 5), Vector2i(23, 7)]:
				fill(image, Rect2i(at, Vector2i(2, 2)), Color(0.65, 1.0, 0.25))
		"worker":
			# A hard hat and a hammer.
			var suit := Color(0.95, 0.62, 0.20)
			block(image, Rect2i(8, 9, 8, 7), suit)
			block(image, Rect2i(9, 4, 6, 5), Color(0.85, 0.66, 0.50))
			block(image, Rect2i(8, 2, 8, 3), GOLD)
			fill(image, Rect2i(13, 6, 1, 1), Color(0.10, 0.08, 0.06))
			fill(image, Rect2i(9, 16, 2, 3), suit.darkened(0.45))
			fill(image, Rect2i(13, 16, 2, 3), suit.darkened(0.45))
			fill(image, Rect2i(16, 10, 3, 2), suit.darkened(0.15))
			fill(image, Rect2i(19, 5, 1, 9), Color(0.55, 0.36, 0.17))
			block(image, Rect2i(17, 3, 6, 3), Color(0.62, 0.64, 0.68))
		"woodcutter":
			# A green cap and an axe, beside a stump.
			var shirt := Color(0.36, 0.62, 0.30)
			block(image, Rect2i(8, 9, 8, 7), shirt)
			block(image, Rect2i(9, 4, 6, 5), Color(0.85, 0.66, 0.50))
			block(image, Rect2i(8, 2, 7, 3), shirt.darkened(0.3))
			fill(image, Rect2i(13, 6, 1, 1), Color(0.10, 0.08, 0.06))
			fill(image, Rect2i(9, 16, 2, 3), Color(0.25, 0.20, 0.16))
			fill(image, Rect2i(13, 16, 2, 3), Color(0.25, 0.20, 0.16))
			fill(image, Rect2i(16, 10, 3, 2), shirt.darkened(0.15))
			fill(image, Rect2i(19, 3, 1, 11), Color(0.55, 0.36, 0.17))
			block(image, Rect2i(20, 3, 4, 5), Color(0.72, 0.75, 0.80))
			block(image, Rect2i(2, 14, 5, 5), Color(0.55, 0.36, 0.20))
			fill(image, Rect2i(2, 14, 5, 1), Color(0.86, 0.68, 0.42))
		"upgrade":
			# Two arrowheads pointing up.
			for top: int in [2, 10]:
				for i: int in range(8):
					fill(image, Rect2i(12 - i, top + i, 3, 3), GREEN.darkened(i * 0.03))
					fill(image, Rect2i(12 + i, top + i, 3, 3), GREEN.darkened(0.15 + i * 0.03))
		"demolish":
			# A tower breaking apart under a red bar. No tool, so that nobody takes it for a
			# way to build or upgrade.
			var stone := Color(0.52, 0.51, 0.50)
			block(image, Rect2i(7, 3, 12, 4), stone.lightened(0.08))
			block(image, Rect2i(9, 7, 8, 7), stone)
			for x: int in [2, 8, 14, 20]:
				block(image, Rect2i(x, 17, 4, 4), stone.darkened(0.15))
			for i: int in range(18):
				fill(image, Rect2i(3 + i, 18 - i, 4, 3), Color(0.92, 0.20, 0.14))
		"civic":
			# A house with a lit door.
			var wall := Color(0.80, 0.63, 0.25)
			for i: int in range(7):
				fill(image, Rect2i(12 - i * 2, 2 + i, 2 + i * 4, 1), Color(0.70, 0.28, 0.18).darkened(i * 0.04))
			block(image, Rect2i(4, 9, 18, 10), wall)
			fill(image, Rect2i(11, 12, 4, 7), Color(1.0, 0.92, 0.55))
			fill(image, Rect2i(6, 12, 3, 3), Color(0.25, 0.18, 0.10))
			fill(image, Rect2i(17, 12, 3, 3), Color(0.25, 0.18, 0.10))
		"military":
			# Crossed swords.
			var steel := Color(0.78, 0.81, 0.86)
			for i: int in range(13):
				fill(image, Rect2i(5 + i, 1 + i, 3, 2), steel.darkened(0.2))
				fill(image, Rect2i(18 - i, 1 + i, 3, 2), steel)
			for i: int in range(5):
				fill(image, Rect2i(15 + i, 17 - i, 2, 2), GOLD)
				fill(image, Rect2i(9 - i, 17 - i, 2, 2), GOLD)
			for i: int in range(4):
				fill(image, Rect2i(18 + i, 15 + i, 2, 2), Color(0.55, 0.36, 0.17))
				fill(image, Rect2i(6 - i, 15 + i, 2, 2), Color(0.55, 0.36, 0.17))
		"defensive":
			# A shield.
			var face := Color(0.25, 0.42, 0.68)
			for y: int in range(19):
				var half := 9 if y < 9 else 9 - (y - 8) * (y - 8) / 12
				fill(image, Rect2i(13 - half, 1 + y, half * 2, 1), GOLD.darkened(y * 0.02))
				if y > 1 and half > 2 and y < 17:
					fill(image, Rect2i(15 - half, 1 + y, half - 2, 1), face.lightened(0.15))
					fill(image, Rect2i(13, 1 + y, half - 2, 1), face.darkened(0.15))
			fill(image, Rect2i(12, 3, 2, 14), GOLD)
			fill(image, Rect2i(6, 7, 14, 2), GOLD)
		"attack":
			# A sword, point up.
			var steel := Color(0.78, 0.81, 0.86)
			for i: int in range(12):
				fill(image, Rect2i(9 + i, 12 - i, 3, 2), steel.darkened(0.1))
				fill(image, Rect2i(10 + i, 13 - i, 2, 1), steel.lightened(0.3))
			for i: int in range(7):
				fill(image, Rect2i(6 + i, 9 + i, 2, 2), RED)
			for i: int in range(4):
				fill(image, Rect2i(7 - i, 14 + i, 2, 2), Color(0.55, 0.36, 0.17))
		"move":
			# An arrow to the right.
			block(image, Rect2i(3, 8, 11, 6), GREEN.darkened(0.1))
			for i: int in range(9):
				fill(image, Rect2i(14 + i, 2 + i, 1, 18 - i * 2), GREEN.darkened(i * 0.03))
		"stop":
			# An eight-sided sign with a bar.
			for y: int in range(18):
				var cut := maxi(maxi(5 - y, y - 12), 0)
				fill(image, Rect2i(4 + cut, 2 + y, 18 - cut * 2, 1), RED.darkened(y * 0.015))
			block(image, Rect2i(7, 9, 12, 4), Color(0.92, 0.92, 0.88))
		"hold":
			# A pointed steel shield with a chevron.
			var steel := Color(0.55, 0.60, 0.70)
			for y: int in range(18):
				var half := 8 if y < 9 else 8 - (y - 8) * (y - 8) / 12
				fill(image, Rect2i(13 - half, 2 + y, half * 2, 1), steel.darkened(0.45))
				if y > 0 and half > 1 and y < 16:
					fill(image, Rect2i(14 - half, 2 + y, half * 2 - 2, 1), steel.darkened(y * 0.015))
			for i: int in range(6):
				fill(image, Rect2i(12 - i, 6 + i, 2, 3), GOLD)
				fill(image, Rect2i(12 + i, 6 + i, 2, 3), GOLD)
		"build":
			# A hammer over a half-finished wall.
			for row: int in range(2):
				for column: int in range(3 - row):
					block(image, Rect2i(2 + column * 7 + row * 3, 17 - row * 4, 6, 3), Color(0.60, 0.57, 0.54))
			for i: int in range(8):
				fill(image, Rect2i(13 + i, 11 - i, 2, 2), Color(0.55, 0.36, 0.17))
			for i: int in range(6):
				fill(image, Rect2i(16 + i, 1 + i, 4, 3), Color(0.62, 0.64, 0.68).darkened(i * 0.04))
		"back":
			for i: int in range(8):
				fill(image, Rect2i(4 + i, 10 - i, 1, 1 + i * 2), GOLD)
			block(image, Rect2i(12, 8, 10, 5), GOLD)
		"cancel":
			for i: int in range(14):
				fill(image, Rect2i(5 + i, 4 + i, 3, 2), Color(0.92, 0.20, 0.14))
				fill(image, Rect2i(18 - i, 4 + i, 3, 2), Color(0.92, 0.20, 0.14))
		"pause":
			block(image, Rect2i(7, 4, 5, 14), GOLD)
			block(image, Rect2i(15, 4, 5, 14), GOLD)
		"resume":
			for i: int in range(8):
				fill(image, Rect2i(8, 4 + i, 1 + i * 2, 1), GREEN)
				fill(image, Rect2i(8, 18 - i, 1 + i * 2, 1), GREEN.darkened(0.2))
		"money":
			for coin: int in range(3):
				var y := 15 - coin * 4
				block(image, Rect2i(5 + coin % 2 * 2, y, 14, 4), GOLD.darkened(0.08))
				fill(image, Rect2i(8 + coin % 2 * 2, y + 1, 8, 1), GOLD.lightened(0.45))
			block(image, Rect2i(8, 3, 11, 4), GOLD)
		"stone":
			var rock := Color(0.58, 0.61, 0.67)
			block(image, Rect2i(3, 10, 11, 9), rock.darkened(0.12))
			block(image, Rect2i(13, 12, 10, 7), rock.darkened(0.25))
			block(image, Rect2i(8, 4, 10, 9), rock.lightened(0.1))
		"timber":
			var wood := Color(0.55, 0.36, 0.19)
			for at: Vector2i in [Vector2i(2, 13), Vector2i(4, 8), Vector2i(6, 3)]:
				block(image, Rect2i(at, Vector2i(18, 5)), wood)
				fill(image, Rect2i(at, Vector2i(4, 5)), Color(0.85, 0.66, 0.40))
				fill(image, Rect2i(at + Vector2i(1, 1), Vector2i(2, 3)), Color(0.62, 0.42, 0.22))
		"organic":
			var flesh := Color(0.80, 0.22, 0.30)
			block(image, Rect2i(5, 7, 16, 9), flesh)
			block(image, Rect2i(8, 4, 8, 14), flesh.lightened(0.08))
			fill(image, Rect2i(10, 6, 3, 2), Color(1.0, 0.72, 0.72))
			fill(image, Rect2i(14, 10, 2, 6), flesh.darkened(0.45))   # veins
			fill(image, Rect2i(8, 12, 6, 1), flesh.darkened(0.45))
			fill(image, Rect2i(11, 18, 2, 3), Color(0.55, 0.85, 0.25))
			fill(image, Rect2i(18, 16, 2, 2), Color(0.55, 0.85, 0.25))
		"supplies":
			block(image, Rect2i(7, 7, 13, 12), Color(0.70, 0.50, 0.25))
			fill(image, Rect2i(7, 12, 13, 2), Color(0.38, 0.25, 0.11))
			fill(image, Rect2i(12, 7, 3, 12), Color(0.38, 0.25, 0.11))
			block(image, Rect2i(5, 4, 17, 4), Color(0.82, 0.62, 0.33))
		_:
			block(image, Rect2i(5, 4, 16, 14), color)


## Dusk sky and ground behind building pictures.
static func _paint_scenery(image: Image) -> void:
	for y: int in range(ICON_SIZE.y):
		var sky := Color(0.10, 0.13, 0.20).lerp(Color(0.42, 0.30, 0.24), y / 16.0)
		fill(image, Rect2i(0, y, ICON_SIZE.x, 1), sky if y < 16 else Color(0.18, 0.24, 0.13))
	fill(image, Rect2i(0, 16, ICON_SIZE.x, 1), Color(0.26, 0.33, 0.18))


static func fill(image: Image, rect: Rect2i, color: Color) -> void:
	image.fill_rect(rect.intersection(Rect2i(Vector2i.ZERO, image.get_size())), color)


## A rectangle lit from the top left.
static func block(image: Image, rect: Rect2i, color: Color) -> void:
	if not rect.has_area():
		return
	fill(image, rect, color)
	if rect.size.y > 1:
		fill(image, Rect2i(rect.position.x, rect.end.y - 1, rect.size.x, 1), color.darkened(0.35))
	fill(image, Rect2i(rect.end.x - 1, rect.position.y, 1, rect.size.y), color.darkened(0.35))
	fill(image, Rect2i(rect.position.x, rect.position.y, rect.size.x - 1, 1), color.lightened(0.3))
