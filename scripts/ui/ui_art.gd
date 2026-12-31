## UiArt — colors, fonts, icons and frames for the interface.
## Everything is drawn in code: carved stone and worn bronze, lit from the top left, with
## details as small as one interface unit.
class_name UiArt
extends RefCounted

const TEXT := Color(0.86, 0.88, 0.80)
const TEXT_DIM := Color(0.66, 0.68, 0.61)
const GOLD := Color(1.0, 0.82, 0.30)
const GREEN := Color(0.36, 0.90, 0.32)
const YELLOW := Color(0.95, 0.85, 0.25)
const RED := Color(0.95, 0.27, 0.20)
const SCREEN := Color(0.035, 0.05, 0.045)

const METAL := Color(0.205, 0.195, 0.180)
const METAL_LIGHT := Color(0.46, 0.43, 0.38)
const METAL_DARK := Color(0.075, 0.068, 0.062)
const BRASS := Color(0.56, 0.40, 0.17)
const BRASS_LIGHT := Color(0.93, 0.76, 0.42)
const BRASS_DARK := Color(0.24, 0.15, 0.06)
const OUTLINE := Color(0.02, 0.018, 0.015)

## Width of the frame around a plate, in interface units.
const FRAME: int = 8
## The rod of bronze in that frame, from the outside in.
const ROD: Array[Color] = [
	OUTLINE, BRASS_DARK, BRASS_LIGHT, BRASS, BRASS_DARK, OUTLINE,
]
const STUD_SIZE: int = 14

## Icons are written down on a grid of this size, and shown at twice that.
const ICON_SIZE := Vector2i(26, 22)
const ICON_SHOWN := Vector2i(52, 44)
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
static var _metal: ImageTexture = null
static var _stud: ImageTexture = null
static var _sheen: Image = null
static var _shade_down: GradientTexture2D = null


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


## Worn stone, lighter at the top.
static func draw_stone(item: CanvasItem, rect: Rect2) -> void:
	item.draw_texture_rect(metal(), rect, true)
	draw_shade(item, rect, Color(1.0, 1.0, 1.0, 0.9))


## Light that fades from the top and shadow that gathers at the bottom.
static func draw_shade(item: CanvasItem, rect: Rect2, strength: Color = Color.WHITE) -> void:
	if _shade_down == null:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		gradient.colors = PackedColorArray([
			Color(1.0, 0.95, 0.85, 0.13), Color(0.5, 0.45, 0.4, 0.0), Color(0.0, 0.0, 0.0, 0.42)
		])
		_shade_down = GradientTexture2D.new()
		_shade_down.gradient = gradient
		_shade_down.width = 4
		_shade_down.height = 64
		_shade_down.fill_to = Vector2(0.0, 1.0)
	item.draw_texture_rect(_shade_down, rect, false, strength)


## A stone plate in a frame of bronze.
static func draw_plate(item: CanvasItem, rect: Rect2, rivets: bool = true) -> void:
	draw_stone(item, rect)
	for i: int in range(ROD.size()):
		# The far side of the rod lies in its own shadow.
		draw_bevel(item, rect.grow(-i), ROD[i], ROD[i].darkened(0.28))
	draw_bevel(item, rect.grow(-ROD.size()), METAL_DARK, METAL_LIGHT.darkened(0.3))
	draw_bevel(item, rect.grow(-ROD.size() - 1.0), Color(METAL_DARK, 0.5), Color(METAL_LIGHT, 0.25))
	if not rivets:
		return
	var reach := float(STUD_SIZE) - 2.0
	for corner: Vector2 in [
		rect.position - Vector2.ONE * 2.0,
		Vector2(rect.end.x - reach, rect.position.y - 2.0),
		Vector2(rect.position.x - 2.0, rect.end.y - reach),
		rect.end - Vector2.ONE * reach,
	]:
		item.draw_texture_rect(stud(), Rect2(corner, Vector2.ONE * STUD_SIZE), false)


## A dark slip with a thin edge, for what lies on the map for a moment or stays out of the way.
## The map shines through a little.
static func draw_slip(item: CanvasItem, rect: Rect2) -> void:
	item.draw_rect(rect, Color(SCREEN, 0.86))
	draw_bevel(item, rect, OUTLINE, OUTLINE)
	draw_bevel(item, rect.grow(-1.0), BRASS, BRASS.darkened(0.35))
	draw_bevel(item, rect.grow(-2.0), Color(OUTLINE, 0.6), Color(OUTLINE, 0.6))


## A dark screen sunk into a plate. rect is the visible screen itself; the rim
## is drawn around it.
static func draw_screen(item: CanvasItem, rect: Rect2) -> void:
	draw_bevel(item, rect.grow(4.0), Color(METAL_DARK, 0.5), Color(METAL_LIGHT, 0.35))
	draw_bevel(item, rect.grow(3.0), METAL_DARK, METAL_LIGHT.darkened(0.15))
	draw_bevel(item, rect.grow(2.0), OUTLINE, BRASS_DARK)
	draw_bevel(item, rect.grow(1.0), OUTLINE, OUTLINE)
	item.draw_rect(rect, SCREEN)
	# The rim throws a shadow into it.
	for i: int in range(6):
		draw_bevel(item, rect.grow(-i), Color(0.0, 0.0, 0.0, 0.5 - i * 0.08), Color(0.0, 0.0, 0.0, 0.0))


## An empty place for a button, sunk into a screen.
static func draw_socket(item: CanvasItem, rect: Rect2) -> void:
	item.draw_rect(rect, Color(METAL_DARK, 0.45))
	draw_bevel(item, rect, OUTLINE, Color(METAL, 0.8))
	draw_bevel(item, rect.grow(-1.0), OUTLINE, Color(METAL, 0.35))


## A health bar.
static func draw_health(item: CanvasItem, rect: Rect2, fraction: float) -> void:
	draw_bar(item, rect, fraction, health_color(fraction))


## A bar like a glass tube, with a mark at every tenth.
static func draw_bar(item: CanvasItem, rect: Rect2, fraction: float, color: Color) -> void:
	item.draw_rect(rect, OUTLINE)
	draw_bevel(item, rect, BRASS_DARK, BRASS_DARK.lightened(0.12))
	var inner := rect.grow(-2.0)
	item.draw_rect(inner, Color(0.09, 0.085, 0.08))
	var filled := Rect2(
		inner.position, Vector2(inner.size.x * clampf(fraction, 0.0, 1.0), inner.size.y))
	if filled.size.x > 0.0:
		for y: int in range(int(inner.size.y)):
			var depth := y / maxf(inner.size.y - 1.0, 1.0)
			# Brightest a little below the top.
			var glow := 1.0 - absf(depth - 0.28) * 1.15
			item.draw_rect(
				Rect2(filled.position + Vector2(0.0, y), Vector2(filled.size.x, 1.0)),
				color.darkened(0.55).lerp(color.lightened(0.22), clampf(glow, 0.0, 1.0))
			)
	if inner.size.x > 100.0:
		for i: int in range(1, 10):
			item.draw_rect(Rect2(
				roundf(inner.position.x + inner.size.x * i / 10.0), inner.position.y, 1.0, inner.size.y
			), Color(0.0, 0.0, 0.0, 0.45))


## Weathered stone that tiles, with cracks and pits.
static func metal() -> ImageTexture:
	if _metal != null:
		return _metal
	const SIZE: int = 192
	var clouds := _noise_image(SIZE, 3, 0.018, FastNoiseLite.TYPE_SIMPLEX_SMOOTH)
	var grain := _noise_image(SIZE, 8, 0.32, FastNoiseLite.TYPE_VALUE)
	var cracks := FastNoiseLite.new()
	cracks.seed = 21
	cracks.noise_type = FastNoiseLite.TYPE_CELLULAR
	cracks.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	cracks.frequency = 0.028
	cracks.domain_warp_enabled = true
	cracks.domain_warp_amplitude = 14.0
	cracks.domain_warp_frequency = 0.05
	var seams := cracks.get_seamless_image(SIZE, SIZE, false, false, 0.2, false)
	seams.convert(Image.FORMAT_L8)
	var cloud_data := clouds.get_data()
	var grain_data := grain.get_data()
	var seam_data := seams.get_data()
	var pixels := PackedByteArray()
	pixels.resize(SIZE * SIZE * 3)
	var lowest := 255
	for value: int in seam_data:
		lowest = mini(lowest, value)
	for i: int in range(SIZE * SIZE):
		var shade := 0.80 + cloud_data[i] / 255.0 * 0.30 + (grain_data[i] / 255.0 - 0.5) * 0.30
		var depth := (seam_data[i] - lowest) / 255.0
		if depth < 0.05:
			shade *= 0.62 + depth * 7.0
		pixels[i * 3] = clampi(int(METAL.r * shade * 255.0), 0, 255)
		pixels[i * 3 + 1] = clampi(int(METAL.g * shade * 255.0), 0, 255)
		pixels[i * 3 + 2] = clampi(int(METAL.b * shade * 255.0), 0, 255)
	_metal = ImageTexture.create_from_image(
		Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGB8, pixels))
	return _metal


static func _noise_image(size: int, noise_seed: int, frequency: float, type: FastNoiseLite.NoiseType) -> Image:
	var noise := FastNoiseLite.new()
	noise.seed = noise_seed
	noise.noise_type = type
	noise.frequency = frequency
	var image := noise.get_seamless_image(size, size)
	image.convert(Image.FORMAT_L8)
	return image


## A bronze boss for the corner of a frame: a square block with a dome on it.
static func stud() -> ImageTexture:
	if _stud != null:
		return _stud
	var size := STUD_SIZE
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var light := Vector3(-0.5, -0.6, 0.62).normalized()
	for y: int in range(size):
		for x: int in range(size):
			var at := (Vector2(x, y) + Vector2.ONE * 0.5) / size * 2.0 - Vector2.ONE
			var edge := maxf(absf(at.x), absf(at.y))
			if edge > 0.94:
				continue
			var normal := Vector3(0.0, 0.0, 1.0)
			var color := BRASS.darkened(0.15)
			if edge > 0.86:
				color = OUTLINE
			elif edge > 0.72:   # the sloping edge of the block
				normal = Vector3(at.x if absf(at.x) > absf(at.y) else 0.0,
					at.y if absf(at.y) >= absf(at.x) else 0.0, 0.7).normalized()
			var out := at.length()
			if out < 0.50:
				normal = Vector3(at.x, at.y, sqrt(maxf(0.30 - out * out, 0.02))).normalized()
				color = BRASS.lightened(0.08)
			elif out < 0.58:
				color = OUTLINE
			var lit := maxf(normal.dot(light), 0.0)
			image.set_pixel(x, y, color.darkened(0.7).lerp(color.lightened(0.45), lit * lit * 1.05))
	_stud = ImageTexture.create_from_image(image)
	return _stud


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
	return _icons[id]


## Show another picture for an id, everywhere at once. It must be as big as the others.
static func set_icon(id: String, picture: Image) -> void:
	icon(id).set_image(picture)


## The dusk that buildings and units stand in, as big as an icon.
static func scenery() -> Image:
	var image := Image.create(ICON_SIZE.x, ICON_SIZE.y, false, Image.FORMAT_RGBA8)
	_paint_scenery(image)
	image.resize(ICON_SHOWN.x, ICON_SHOWN.y, Image.INTERPOLATE_NEAREST)
	return image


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
