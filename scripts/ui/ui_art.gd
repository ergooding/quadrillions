## UiArt — colors, fonts, icons and frames for the interface.
## Everything is drawn in code: the consoles of a bunker, with cast metal cases, green picture
## tubes and big brown keys, lit from the top left.
class_name UiArt
extends RefCounted

# What the tubes show.
const SCREEN := Color(0.01, 0.055, 0.025)
const TEXT := Color(0.80, 1.0, 0.78)
const TEXT_DIM := Color(0.36, 0.72, 0.42)
## Names, titles and what stands out.
const INK := Color(0.38, 1.0, 0.45)
## Frames and lines on a tube.
const TRACE := Color(0.10, 0.36, 0.16)
const GREEN := Color(0.66, 1.0, 0.26)
const YELLOW := Color(1.0, 0.82, 0.25)
const RED := Color(1.0, 0.36, 0.20)

# What the consoles are made of.
const METAL := Color(0.27, 0.285, 0.245)
const METAL_LIGHT := Color(0.47, 0.49, 0.43)
const METAL_DARK := Color(0.085, 0.09, 0.075)
const OUTLINE := Color(0.02, 0.018, 0.015)
## Letters and pictures printed on metal and keys.
const PRINT := Color(1.0, 0.89, 0.62)
const PRINT_DIM := Color(0.62, 0.56, 0.42)
## Lamps that are lit, and the frame of what is in use.
const AMBER := Color(1.0, 0.70, 0.18)
const KEY := Color(0.36, 0.20, 0.115)
## The keys that matter most, and those that take something away.
const KEY_MAIN := Color(0.64, 0.28, 0.08)
const KEY_DANGER := Color(0.60, 0.12, 0.075)

## Width of the frame around a plate, in interface units.
const FRAME: int = 8
## How round the corners of cases, tubes and keys are.
const CASE_CORNER: int = 6
const TUBE_CORNER: int = 5

## Icons are written down on a grid of this size, and shown at twice that.
const ICON_SIZE := Vector2i(26, 22)
const ICON_SHOWN := Vector2i(52, 44)
## Signs that aren't in IconArt.
const SIGNS: Array[String] = [
	"upgrade", "demolish", "attack", "move", "stop", "hold", "build", "back", "cancel", "pause", "resume",
]
## Colors that icons are painted with.
const PAINT_GOLD := Color(1.0, 0.82, 0.30)
const PAINT_GREEN := Color(0.36, 0.90, 0.32)
const PAINT_RED := Color(0.95, 0.27, 0.20)
## Hard pixels everywhere: Evan doesn't want anything smoothed.
const FILTER := CanvasItem.TEXTURE_FILTER_NEAREST

## The dark edge of text that is drawn on the map: where it lies, in interface units.
const EDGES: Array[Vector2] = [
	Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 1), Vector2(2, 2),
]

static var _fonts: Dictionary = {}     # scale -> FontFile
static var _edged_fonts: Dictionary = {}   # the same with a dark edge around the letters
static var _filled_for: float = 0.0    # the scale of the window that they were drawn for
static var _icons: Dictionary = {}     # name -> ImageTexture
static var _grain: ImageTexture = null
static var _sheen: Image = null
static var _rounds: Dictionary = {}    # [color, radius] -> StyleBoxFlat
static var _symbols: Dictionary = {}   # ImageTexture of an icon that is no picture -> its print


static func font(scale: float = 2.0) -> FontFile:
	return _font_in(_fonts, scale)


## The same letters with a dark edge, for draw_text.
static func edged_font(scale: float = 2.0) -> FontFile:
	return _font_in(_edged_fonts, scale)


static func _font_in(fonts: Dictionary, scale: float) -> FontFile:
	if not fonts.has(scale):
		if _fonts.is_empty() and _edged_fonts.is_empty():
			_window().size_changed.connect(_refill_fonts)
		fonts[scale] = FontFile.new()
		_fill(fonts, scale)
	return fonts[scale]


static func _fill(fonts: Dictionary, scale: float) -> void:
	var edges: Array[Vector2] = []
	if is_same(fonts, _edged_fonts):
		edges = EDGES
	PixelFont.fill(fonts[scale], scale, _window_scale(), edges, Color(OUTLINE, 0.8))


## The letters are drawn for the pixels of the window, so they change with it.
static func _refill_fonts() -> void:
	if is_equal_approx(_filled_for, _window_scale()):
		return
	for fonts: Dictionary in [_fonts, _edged_fonts]:
		for scale: float in fonts:
			_fill(fonts, scale)
	_filled_for = _window_scale()


static func _window() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


## Pixels of the window per interface unit.
static func _window_scale() -> float:
	return _window().get_final_transform().get_scale().x


## A label in the interface font with a shadow.
static func label(text: String = "", color: Color = TEXT, scale: float = 2.0) -> Label:
	var result := Label.new()
	result.text = text
	style_label(result, color, scale)
	return result


## Give a label the interface font and shadow.
static func style_label(result: Label, color: Color, scale: float = 2.0) -> void:
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.texture_filter = FILTER
	result.add_theme_font_override("font", font(scale))
	result.add_theme_font_size_override("font_size", font(scale).fixed_size)
	result.add_theme_color_override("font_color", color)
	result.add_theme_color_override("font_shadow_color", OUTLINE)
	result.add_theme_constant_override("shadow_offset_x", maxi(roundi(scale * 0.6), 1))
	result.add_theme_constant_override("shadow_offset_y", maxi(roundi(scale * 0.6), 1))
	result.add_theme_constant_override("line_spacing", 2)


## Write a line of text with a dark edge, from a Control's _draw(). Returns how wide it is.
static func draw_text(
	item: CanvasItem, text: String, at: Vector2, color: Color, scale: float = 2.0
) -> float:
	var letters := edged_font(scale)
	item.draw_string(letters, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters.fixed_size, color)
	return text_width(text, scale)


## An icon with a number behind it. Returns where it ends.
static func draw_amount(
	item: CanvasItem, at: Vector2, id: String, text: String, color: Color, scale: float = 2.0
) -> float:
	var icon_size := Vector2(ICON_SIZE) * scale * 0.5
	item.draw_texture_rect(icon(id), Rect2(at, icon_size), false)
	var x := at.x + icon_size.x + 4.0
	var baseline := at.y + icon_size.y * 0.5 + cap_height(scale) * 0.5
	return x + draw_text(item, text, Vector2(x, baseline), color, scale)


static func text_width(text: String, scale: float = 2.0) -> float:
	var letters := font(scale)
	return letters.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters.fixed_size).x


## How high a capital really is, in interface units.
static func cap_height(scale: float) -> float:
	return PixelFont.unit_of(scale, _window_scale()) * PixelFont.CAP_HEIGHT


## 4.0 as "4" and 0.8 as "0.8".
static func number(value: float) -> String:
	return str(snappedf(value, 0.1)).trim_suffix(".0")


static func health_color(fraction: float) -> Color:
	if fraction > 0.6:
		return GREEN
	return YELLOW if fraction > 0.3 else RED


# ---------------------------------------------------------------------------
# Frames. Call these from a Control's _draw().
# ---------------------------------------------------------------------------

## Outline a rectangle with separate top-left and bottom-right colors.
static func draw_bevel(
	item: CanvasItem, rect: Rect2, light: Color, dark: Color, width: float = 1.0
) -> void:
	item.draw_rect(Rect2(rect.position, Vector2(rect.size.x, width)), light)
	item.draw_rect(Rect2(rect.position, Vector2(width, rect.size.y)), light)
	item.draw_rect(Rect2(rect.position.x, rect.end.y - width, rect.size.x, width), dark)
	item.draw_rect(Rect2(rect.end.x - width, rect.position.y, width, rect.size.y), dark)


## A filled rectangle with round corners, in hard pixels.
static func draw_round(item: CanvasItem, rect: Rect2, color: Color, radius: int) -> void:
	var id := [color, radius]
	if not _rounds.has(id):
		var style := StyleBoxFlat.new()
		style.bg_color = color
		style.set_corner_radius_all(radius)
		style.corner_detail = 6
		style.anti_aliasing = false
		_rounds[id] = style
	item.draw_style_box(_rounds[id], rect)


## Cast metal with a thick lower lip, and small screws in its corners.
static func draw_plate(item: CanvasItem, rect: Rect2, screws: bool = true) -> void:
	draw_round(item, rect, METAL_DARK, CASE_CORNER)
	draw_round(item, rect.grow(-1.0), METAL.darkened(0.35), CASE_CORNER - 1)
	draw_round(
		item, Rect2(rect.position + Vector2.ONE, rect.size - Vector2(2.0, 5.0)), METAL_LIGHT,
		CASE_CORNER - 1)
	var face := Rect2(rect.position + Vector2.ONE * 2.0, rect.size - Vector2(4.0, 7.0))
	draw_round(item, face, METAL, CASE_CORNER - 2)
	draw_grain(item, face.grow(-3.0), METAL)
	if not screws:
		return
	for corner: Vector2 in [
		rect.position + Vector2(3.0, 3.0), Vector2(rect.end.x - 10.0, rect.position.y + 3.0),
		Vector2(rect.position.x + 3.0, rect.end.y - 12.0), rect.end - Vector2(10.0, 12.0),
	]:
		draw_round(item, Rect2(corner, Vector2.ONE * 7.0), METAL_DARK, 3)
		draw_round(item, Rect2(corner + Vector2.ONE, Vector2.ONE * 5.0), METAL_LIGHT, 2)
		item.draw_rect(Rect2(corner + Vector2(2.0, 3.0), Vector2(3.0, 1.0)), METAL_DARK)


## The rough surface of cast metal or molded plastic, over a color.
static func draw_grain(item: CanvasItem, rect: Rect2, color: Color) -> void:
	item.draw_texture_rect(grain(), rect, true, color)


## A dark slip with a thin edge, for what lies on the map for a moment or stays out of the way.
## The map shines through a little.
static func draw_slip(item: CanvasItem, rect: Rect2) -> void:
	item.draw_rect(rect, Color(SCREEN, 0.90))
	draw_bevel(item, rect, OUTLINE, OUTLINE)
	draw_bevel(item, rect.grow(-1.0), INK.darkened(0.45), INK.darkened(0.6))


## A picture tube sunk into a plate. rect is the visible screen itself; the rim is drawn around
## it. What it shows goes over it, and then a ScreenGlass.
static func draw_screen(item: CanvasItem, rect: Rect2) -> void:
	draw_round(item, Rect2(rect.position - Vector2.ONE * 3.0, rect.size + Vector2.ONE * 7.0), METAL_LIGHT.darkened(0.15), TUBE_CORNER + 3)
	draw_round(item, rect.grow(3.0), OUTLINE, TUBE_CORNER + 2)
	draw_round(item, rect, SCREEN, TUBE_CORNER)
	# It glows a little in the middle.
	for i: int in range(1, 5):
		var in_by := rect.size * 0.07 * i
		draw_round(item, Rect2(rect.position + in_by, rect.size - in_by * 2.0), Color(INK, 0.016), TUBE_CORNER)


## An empty place for a key, cut into the metal.
static func draw_socket(item: CanvasItem, rect: Rect2) -> void:
	draw_round(item, Rect2(rect.position, rect.size + Vector2.ONE), METAL_LIGHT.darkened(0.25), 5)
	draw_round(item, rect, METAL_DARK, 5)
	draw_round(item, rect.grow(-2.0), METAL_DARK.darkened(0.35), 4)


## How far the sides of a key slope inwards, for a key of a size.
static func key_slope(size: Vector2) -> float:
	return 5.0 if minf(size.x, size.y) >= 44.0 else 3.0


## Where the top of a key is that takes up a rectangle.
static func key_top(rect: Rect2, down: bool = false) -> Rect2:
	var slope := key_slope(rect.size)
	return Rect2(
		rect.position + Vector2(slope, slope - 2.0 + (2.0 if down else 0.0)),
		rect.size - Vector2(slope * 2.0, slope * 2.0))


## A big molded key: four sloping sides and a hollow on top.
static func draw_key(
	item: CanvasItem, rect: Rect2, color: Color = KEY, down: bool = false
) -> void:
	draw_round(item, rect, OUTLINE, 4)
	var body := rect.grow(-1.0)
	var top := key_top(rect, down)
	var outer: Array[Vector2] = [
		body.position, Vector2(body.end.x, body.position.y), body.end,
		Vector2(body.position.x, body.end.y)]
	var inner: Array[Vector2] = [
		top.position, Vector2(top.end.x, top.position.y), top.end, Vector2(top.position.x, top.end.y)]
	var shades: Array[Color] = [
		color.lightened(0.20), color.darkened(0.30), color.darkened(0.52), color.darkened(0.12)]
	for i: int in range(4):
		var next := (i + 1) % 4
		item.draw_colored_polygon(
			PackedVector2Array([outer[i], outer[next], inner[next], inner[i]]), shades[i])
	draw_round(item, top.grow(1.0), color.lightened(0.28), 4)
	draw_round(item, Rect2(top.position, top.size + Vector2.ONE), color.darkened(0.25), 4)
	draw_round(item, top, color, 3)
	draw_grain(item, top.grow(-2.0), color)
	# The hollow is darkest at its upper edge, and catches light at the lower one.
	var bands := 6
	for i: int in range(bands):
		var from := roundf(top.size.y * i / bands)
		var to := roundf(top.size.y * (i + 1) / bands)
		var edge := 2.0 if i == 0 or i == bands - 1 else 0.0
		var light := -0.20 + 0.30 * i / (bands - 1)
		item.draw_rect(
			Rect2(top.position + Vector2(edge, from), Vector2(top.size.x - edge * 2.0, to - from)),
			Color(1.0, 0.9, 0.75, light) if light > 0.0 else Color(0.0, 0.0, 0.0, -light))


## A round button in a ring, for what is hit in a hurry.
static func draw_round_key(
	item: CanvasItem, center: Vector2, radius: float, color: Color, down: bool, ring: Color
) -> void:
	for part: Array in [
		[radius, OUTLINE], [radius - 1.0, ring], [radius - 4.0, OUTLINE],
		[radius - 5.0, color.darkened(0.5)],
	]:
		draw_round(
			item, Rect2(center - Vector2.ONE * part[0], Vector2.ONE * part[0] * 2.0), part[1], int(part[0]))
	var cap := radius - 6.0
	var lift := 0.0 if down else 2.0
	var at := center - Vector2(cap, cap + lift - 1.0)
	draw_round(item, Rect2(at, Vector2(cap * 2.0, cap * 2.0 - 1.0)), color.lightened(0.22), int(cap))
	draw_round(
		item, Rect2(at + Vector2(1.0, 2.0), Vector2(cap * 2.0 - 2.0, cap * 2.0 - 3.0)), color, int(cap) - 1)


## A flip switch, up for on.
static func draw_switch(item: CanvasItem, rect: Rect2, on: bool) -> void:
	draw_round(item, Rect2(rect.position, rect.size + Vector2.ONE), METAL_LIGHT, 3)
	draw_round(item, rect, OUTLINE, 3)
	var half := Vector2(rect.size.x - 4.0, floorf(rect.size.y * 0.5) - 1.0)
	var at := rect.position + Vector2(2.0, 2.0 if on else rect.size.y - half.y - 2.0)
	draw_round(item, Rect2(at, half), PRINT.darkened(0.45), 2)
	draw_round(item, Rect2(at, half - Vector2(0.0, 2.0)), PRINT.lerp(Color.WHITE, 0.3) if on else PRINT_DIM, 2)


## A small lamp, dark if it is off.
static func draw_lamp(
	item: CanvasItem, rect: Rect2, is_lit: bool, color: Color = AMBER
) -> void:
	item.draw_rect(rect, OUTLINE)
	item.draw_rect(rect.grow(-1.0), color if is_lit else METAL.darkened(0.45))
	if is_lit:
		item.draw_rect(Rect2(rect.position + Vector2.ONE, Vector2.ONE * 2.0), color.lightened(0.6))


## A health bar.
static func draw_health(item: CanvasItem, rect: Rect2, fraction: float) -> void:
	draw_bar(item, rect, fraction, health_color(fraction))


## A row of small blocks, of which so many are lit.
static func draw_bar(item: CanvasItem, rect: Rect2, fraction: float, color: Color) -> void:
	item.draw_rect(rect, OUTLINE)
	var inner := rect.grow(-1.0)
	var step := 7.0 if rect.size.y >= 12.0 else 5.0
	var count := maxi(int((inner.size.x + 1.0) / step), 1)
	var lit := ceili(clampf(fraction, 0.0, 1.0) * count)
	for i: int in range(count):
		var block := Rect2(inner.position + Vector2(i * step, 0.0), Vector2(step - 2.0, inner.size.y))
		item.draw_rect(block, color if i < lit else color.darkened(0.80))
		if i < lit:
			item.draw_rect(Rect2(block.position, Vector2(block.size.x, 1.0)), color.lightened(0.4))


## Fine grain that tiles, to be drawn in the color of what it is on.
static func grain() -> ImageTexture:
	if _grain != null:
		return _grain
	const SIZE: int = 128
	var clouds := _noise_image(SIZE, 3, 0.02, FastNoiseLite.TYPE_SIMPLEX_SMOOTH).get_data()
	var specks := _noise_image(SIZE, 8, 0.45, FastNoiseLite.TYPE_VALUE).get_data()
	var pixels := PackedByteArray()
	pixels.resize(SIZE * SIZE)
	for i: int in range(SIZE * SIZE):
		pixels[i] = clampi(int(222.0 + clouds[i] * 0.07 + specks[i] * 0.07), 0, 255)
	_grain = ImageTexture.create_from_image(
		Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_L8, pixels))
	return _grain


static func _noise_image(size: int, noise_seed: int, frequency: float, type: FastNoiseLite.NoiseType) -> Image:
	var noise := FastNoiseLite.new()
	noise.seed = noise_seed
	noise.noise_type = type
	noise.frequency = frequency
	var image := noise.get_seamless_image(size, size)
	image.convert(Image.FORMAT_L8)
	return image


# ---------------------------------------------------------------------------
# Icons
# ---------------------------------------------------------------------------

## The picture for a command, building or unit id. A type without its own picture
## gets a block in its color. IconStudio replaces those of buildings and units by a picture
## of their model.
static func icon(id: String, color: Color = Color.GRAY) -> ImageTexture:
	if not _icons.has(id):
		var image := Image.create(ICON_SIZE.x, ICON_SIZE.y, false, Image.FORMAT_RGBA8)
		_paint_icon(image, id, color)
		_icons[id] = ImageTexture.create_from_image(_refine(image))
		if is_symbol(id):
			_symbols[_icons[id]] = null
	return _icons[id]


## True for an icon that is a sign for something, not a picture of it.
static func is_symbol(id: String) -> bool:
	return id in SIGNS or (
		IconArt.has(id) and id not in IconArt.THINGS and not Economy.NAMES.has(id))


## An icon as it looks on a key: a symbol is printed in one color, and a picture stays as it is.
static func on_key(shown: Texture2D) -> Texture2D:
	if not _symbols.has(shown):
		return shown
	if _symbols[shown] == null:
		var image := (shown as ImageTexture).get_image()
		for y: int in range(image.get_height()):
			for x: int in range(image.get_width()):
				var color := image.get_pixel(x, y)
				# What is dark in the icon stays a darker shade of the print.
				var depth := clampf(0.75 - color.v, 0.0, 0.6)
				image.set_pixel(x, y, Color(PRINT.lerp(KEY.darkened(0.5), depth), color.a))
		_symbols[shown] = ImageTexture.create_from_image(image)
	return _symbols[shown]


## Show another picture for an id, everywhere at once. It must be as big as the others.
static func set_icon(id: String, picture: Image) -> void:
	icon(id).set_image(picture)
	_symbols.erase(_icons[id])


## Turn a picture on the grid into a finer one: round off its steps, and give it light, shadow
## and some grain.
static func _refine(image: Image) -> Image:
	var fine := _round_steps(image)
	var size := ICON_SHOWN
	if _sheen == null:
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		_sheen = Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
		for y: int in range(size.y):
			for x: int in range(size.x):
				var light := 0.16 - 0.40 * y / size.y - 0.10 * x / size.x + rng.randf_range(-0.07, 0.07)
				_sheen.set_pixel(x, y, Color(1.0, 0.95, 0.85, light) if light > 0.0 else Color(0.02, 0.0, 0.04, -light))
	fine.blend_rect_mask(_sheen, fine, Rect2i(Vector2i.ZERO, size), Vector2i.ZERO)
	return fine


## Twice as fine, with every step of a slanted edge cut in two (the Scale2x method).
static func _round_steps(image: Image) -> Image:
	var size := image.get_size()
	var result := Image.create(size.x * 2, size.y * 2, false, Image.FORMAT_RGBA8)
	for y: int in range(size.y):
		for x: int in range(size.x):
			var here := image.get_pixel(x, y)
			var up := image.get_pixel(x, maxi(y - 1, 0))
			var down := image.get_pixel(x, mini(y + 1, size.y - 1))
			var left := image.get_pixel(maxi(x - 1, 0), y)
			var right := image.get_pixel(mini(x + 1, size.x - 1), y)
			var parts: Array[Color] = [here, here, here, here]
			if up != down and left != right:
				parts = [
					left if left == up else here, right if up == right else here,
					left if left == down else here, right if down == right else here,
				]
			for i: int in range(4):
				result.set_pixel(x * 2 + i % 2, y * 2 + i / 2, parts[i])
	return result


static func _paint_icon(image: Image, id: String, color: Color) -> void:
	if IconArt.has(id):
		IconArt.paint(image, id)
		return
	match id:
		"stone_cutter":
			var steel := Color(0.45, 0.50, 0.60)
			block(image, Rect2i(2, 9, 11, 10), steel)
			fill(image, Rect2i(5, 13, 4, 6), Color(0.06, 0.07, 0.09))
			block(image, Rect2i(3, 5, 3, 4), steel.darkened(0.2))
			block(image, Rect2i(12, 5, 8, 2), PAINT_GOLD.darkened(0.15))   # drill arm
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
			# A torso with a gun for a head, and a fist that punches.
			var skin := Color(0.80, 0.55, 0.42)
			var steel := Color(0.58, 0.62, 0.70)
			block(image, Rect2i(5, 16, 11, 3), steel)
			block(image, Rect2i(6, 8, 9, 8), skin)
			fill(image, Rect2i(10, 10, 1, 6), skin.darkened(0.45))
			fill(image, Rect2i(7, 12, 7, 1), skin.darkened(0.45))
			block(image, Rect2i(3, 7, 5, 4), Color(0.90, 0.17, 0.13))
			block(image, Rect2i(3, 11, 3, 4), skin.darkened(0.1))
			block(image, Rect2i(14, 9, 6, 3), skin)
			block(image, Rect2i(19, 8, 5, 5), skin.lightened(0.12))
			block(image, Rect2i(4, 1, 11, 5), steel.lightened(0.1))
			fill(image, Rect2i(6, 2, 6, 1), Color(0.90, 0.17, 0.13))
			block(image, Rect2i(15, 2, 7, 3), steel.darkened(0.25))
			fill(image, Rect2i(22, 1, 2, 5), Color(0.96, 0.77, 0.30))
			fill(image, Rect2i(9, 6, 3, 2), steel.darkened(0.5))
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
			fill(image, Rect2i(11, 4, 1, 1), PAINT_GOLD)
			fill(image, Rect2i(14, 4, 1, 1), PAINT_GOLD)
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
			block(image, Rect2i(8, 2, 8, 3), PAINT_GOLD)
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
					fill(image, Rect2i(12 - i, top + i, 3, 3), PAINT_GREEN.darkened(i * 0.03))
					fill(image, Rect2i(12 + i, top + i, 3, 3), PAINT_GREEN.darkened(0.15 + i * 0.03))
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
				fill(image, Rect2i(15 + i, 17 - i, 2, 2), PAINT_GOLD)
				fill(image, Rect2i(9 - i, 17 - i, 2, 2), PAINT_GOLD)
			for i: int in range(4):
				fill(image, Rect2i(18 + i, 15 + i, 2, 2), Color(0.55, 0.36, 0.17))
				fill(image, Rect2i(6 - i, 15 + i, 2, 2), Color(0.55, 0.36, 0.17))
		"defensive":
			# A shield.
			var face := Color(0.25, 0.42, 0.68)
			for y: int in range(19):
				var half := 9 if y < 9 else 9 - (y - 8) * (y - 8) / 12
				fill(image, Rect2i(13 - half, 1 + y, half * 2, 1), PAINT_GOLD.darkened(y * 0.02))
				if y > 1 and half > 2 and y < 17:
					fill(image, Rect2i(15 - half, 1 + y, half - 2, 1), face.lightened(0.15))
					fill(image, Rect2i(13, 1 + y, half - 2, 1), face.darkened(0.15))
			fill(image, Rect2i(12, 3, 2, 14), PAINT_GOLD)
			fill(image, Rect2i(6, 7, 14, 2), PAINT_GOLD)
		"attack":
			# A sword, point up.
			var steel := Color(0.78, 0.81, 0.86)
			for i: int in range(12):
				fill(image, Rect2i(9 + i, 12 - i, 3, 2), steel.darkened(0.1))
				fill(image, Rect2i(10 + i, 13 - i, 2, 1), steel.lightened(0.3))
			for i: int in range(7):
				fill(image, Rect2i(6 + i, 9 + i, 2, 2), PAINT_RED)
			for i: int in range(4):
				fill(image, Rect2i(7 - i, 14 + i, 2, 2), Color(0.55, 0.36, 0.17))
		"move":
			# An arrow to the right.
			block(image, Rect2i(3, 8, 11, 6), PAINT_GREEN.darkened(0.1))
			for i: int in range(9):
				fill(image, Rect2i(14 + i, 2 + i, 1, 18 - i * 2), PAINT_GREEN.darkened(i * 0.03))
		"stop":
			# An eight-sided sign with a bar.
			for y: int in range(18):
				var cut := maxi(maxi(5 - y, y - 12), 0)
				fill(image, Rect2i(4 + cut, 2 + y, 18 - cut * 2, 1), PAINT_RED.darkened(y * 0.015))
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
				fill(image, Rect2i(12 - i, 6 + i, 2, 3), PAINT_GOLD)
				fill(image, Rect2i(12 + i, 6 + i, 2, 3), PAINT_GOLD)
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
				fill(image, Rect2i(4 + i, 10 - i, 1, 1 + i * 2), PAINT_GOLD)
			block(image, Rect2i(12, 8, 10, 5), PAINT_GOLD)
		"cancel":
			for i: int in range(14):
				fill(image, Rect2i(5 + i, 4 + i, 3, 2), Color(0.92, 0.20, 0.14))
				fill(image, Rect2i(18 - i, 4 + i, 3, 2), Color(0.92, 0.20, 0.14))
		"pause":
			block(image, Rect2i(7, 4, 5, 14), PAINT_GOLD)
			block(image, Rect2i(15, 4, 5, 14), PAINT_GOLD)
		"resume":
			for i: int in range(8):
				fill(image, Rect2i(8, 4 + i, 1 + i * 2, 1), PAINT_GREEN)
				fill(image, Rect2i(8, 18 - i, 1 + i * 2, 1), PAINT_GREEN.darkened(0.2))
		"money":
			for coin: int in range(3):
				var y := 15 - coin * 4
				block(image, Rect2i(5 + coin % 2 * 2, y, 14, 4), PAINT_GOLD.darkened(0.08))
				fill(image, Rect2i(8 + coin % 2 * 2, y + 1, 8, 1), PAINT_GOLD.lightened(0.45))
			block(image, Rect2i(8, 3, 11, 4), PAINT_GOLD)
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
		"intelligence":   # a brain in a jar
			var brain := Color(0.93, 0.56, 0.66)
			block(image, Rect2i(5, 2, 17, 3), Color(0.55, 0.57, 0.60))
			block(image, Rect2i(6, 5, 15, 13), Color(0.26, 0.52, 0.50))
			block(image, Rect2i(8, 7, 11, 8), brain)
			fill(image, Rect2i(13, 7, 1, 8), brain.darkened(0.5))
			for y: int in [9, 12]:
				fill(image, Rect2i(9, y, 3, 1), brain.darkened(0.35))
				fill(image, Rect2i(15, y, 3, 1), brain.darkened(0.35))
			fill(image, Rect2i(12, 15, 3, 2), brain.darkened(0.2))
			block(image, Rect2i(5, 18, 17, 2), Color(0.55, 0.57, 0.60))
		"supplies":
			block(image, Rect2i(7, 7, 13, 12), Color(0.70, 0.50, 0.25))
			fill(image, Rect2i(7, 12, 13, 2), Color(0.38, 0.25, 0.11))
			fill(image, Rect2i(12, 7, 3, 12), Color(0.38, 0.25, 0.11))
			block(image, Rect2i(5, 4, 17, 4), Color(0.82, 0.62, 0.33))
		_:
			block(image, Rect2i(5, 4, 16, 14), color)


## Dusk sky and ground behind building pictures.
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
