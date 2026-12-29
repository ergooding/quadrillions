## PixelFont — the interface font, drawn for this game and built at startup.
## Each glyph is a list of rows from the top of a capital letter down; "#" is a cell that the
## pen goes through. Rows past the seventh hang below the baseline. Neighboring cells are
## joined by strokes of the pen, in hard pixels: nothing is ever blended or smoothed.
## A cell always takes up a whole number of pixels of the window, so all strokes are equal.
class_name PixelFont
extends RefCounted

const CAP_HEIGHT: int = 7
const DESCENT: int = 2
const LETTER_GAP: int = 1
const SPACE_WIDTH: int = 3

## Half the width and height of the pen, in cells.
const PEN := Vector2(0.60, 0.50)
## How far the feet of a letter stick out, in cells.
const SERIF: float = 0.40
## Letters get darker towards the bottom, in this many steps, like cast metal.
const SHADE: float = 0.24
const SHADES: int = 4

const GLYPHS: Dictionary = {
	"A": ".###./#...#/#...#/#####/#...#/#...#/#...#",
	"B": "####./#...#/#...#/####./#...#/#...#/####.",
	"C": ".###./#...#/#..../#..../#..../#...#/.###.",
	"D": "####./#...#/#...#/#...#/#...#/#...#/####.",
	"E": "#####/#..../#..../####./#..../#..../#####",
	"F": "#####/#..../#..../####./#..../#..../#....",
	"G": ".###./#...#/#..../#.###/#...#/#...#/.###.",
	"H": "#...#/#...#/#...#/#####/#...#/#...#/#...#",
	"I": "###/.#./.#./.#./.#./.#./###",
	"J": "..###/...#./...#./...#./...#./#..#./.##..",
	"K": "#...#/#..#./#.#../##.../#.#../#..#./#...#",
	"L": "#..../#..../#..../#..../#..../#..../#####",
	"M": "#...#/##.##/#.#.#/#.#.#/#...#/#...#/#...#",
	"N": "#...#/##..#/##..#/#.#.#/#..##/#..##/#...#",
	"O": ".###./#...#/#...#/#...#/#...#/#...#/.###.",
	"P": "####./#...#/#...#/####./#..../#..../#....",
	"Q": ".###./#...#/#...#/#...#/#.#.#/#..#./.##.#",
	"R": "####./#...#/#...#/####./#.#../#..#./#...#",
	"S": ".####/#..../#..../.###./....#/....#/####.",
	"T": "#####/..#../..#../..#../..#../..#../..#..",
	"U": "#...#/#...#/#...#/#...#/#...#/#...#/.###.",
	"V": "#...#/#...#/#...#/#...#/#...#/.#.#./..#..",
	"W": "#...#/#...#/#...#/#.#.#/#.#.#/##.##/#...#",
	"X": "#...#/#...#/.#.#./..#../.#.#./#...#/#...#",
	"Y": "#...#/#...#/.#.#./..#../..#../..#../..#..",
	"Z": "#####/....#/...#./..#../.#.../#..../#####",
	"a": "...../...../.###./....#/.####/#...#/.####",
	"b": "#..../#..../####./#...#/#...#/#...#/####.",
	"c": "..../..../.###/#.../#.../#.../.###",
	"d": "....#/....#/.####/#...#/#...#/#...#/.####",
	"e": "...../...../.###./#...#/#####/#..../.####",
	"f": "..##/.#../####/.#../.#../.#../.#..",
	"g": "...../...../.####/#...#/#...#/#...#/.####/....#/.###.",
	"h": "#..../#..../####./#...#/#...#/#...#/#...#",
	"i": "#/./#/#/#/#/#",
	"j": "..#/.../..#/..#/..#/..#/..#/..#/##.",
	"k": "#.../#.../#..#/#.#./##../#.#./#..#",
	"l": "#./#./#./#./#./#./.#",
	"m": "...../...../####./#.#.#/#.#.#/#.#.#/#.#.#",
	"n": "...../...../####./#...#/#...#/#...#/#...#",
	"o": "...../...../.###./#...#/#...#/#...#/.###.",
	"p": "...../...../####./#...#/#...#/#...#/####./#..../#....",
	"q": "...../...../.####/#...#/#...#/#...#/.####/....#/....#",
	"r": "..../..../#.##/##../#.../#.../#...",
	"s": "..../..../.###/#.../.##./...#/###.",
	"t": ".#../.#../####/.#../.#../.#../..##",
	"u": "...../...../#...#/#...#/#...#/#...#/.####",
	"v": "...../...../#...#/#...#/#...#/.#.#./..#..",
	"w": "...../...../#...#/#.#.#/#.#.#/#.#.#/.#.#.",
	"x": "...../...../#...#/.#.#./..#../.#.#./#...#",
	"y": "...../...../#...#/#...#/#...#/#...#/.####/....#/.###.",
	"z": "..../..../####/...#/.##./#.../####",
	"0": ".###./#...#/#..##/#.#.#/##..#/#...#/.###.",
	"1": ".#./##./.#./.#./.#./.#./###",
	"2": ".###./#...#/....#/...#./..#../.#.../#####",
	"3": "####./....#/....#/.###./....#/....#/####.",
	"4": "...#./..##./.#.#./#..#./#####/...#./...#.",
	"5": "#####/#..../####./....#/....#/#...#/.###.",
	"6": ".###./#..../#..../####./#...#/#...#/.###.",
	"7": "#####/....#/...#./..#../..#../.#.../.#...",
	"8": ".###./#...#/#...#/.###./#...#/#...#/.###.",
	"9": ".###./#...#/#...#/.####/....#/....#/.###.",
	".": "./././././#",
	",": "../../../../../.#/.#/#.",
	":": "././#/././#/.",
	";": "../../.#/../../.#/.#/#.",
	"!": "#/#/#/#/#/./#",
	"?": ".###./#...#/....#/...#./..#../...../..#..",
	"'": "#/#/.",
	"\"": "#.#/#.#/...",
	"-": ".../.../.../###/.../.../...",
	"+": "...../...../..#../..#../#####/..#../..#..",
	"/": "...#/...#/..#./..#./.#../#.../#...",
	"%": "##..#/##..#/...#./..#../.#.../#..##/#..##",
	"(": ".#/#./#./#./#./#./.#",
	")": "#./.#/.#/.#/.#/.#/#.",
	"[": "##/#./#./#./#./#./##",
	"]": "##/.#/.#/.#/.#/.#/##",
	"=": "..../..../####/..../####/..../....",
	"<": "...#/..#./.#../#.../.#../..#./...#",
	">": "#.../.#../..#./...#/..#./.#../#...",
	"*": "...../#.#.#/.###./#####/.###./#.#.#/.....",
	"#": ".#.#./.#.#./#####/.#.#./#####/.#.#./.#.#.",
	"_": "..../..../..../..../..../..../####",
}


## Fill a font with each cell covering about scale x scale interface units, for a window with
## so many pixels per unit. Can be done again when the window changes. The letters get an edge
## behind them for each offset, in interface units, in a color that is dark enough to stay so
## whatever color the text has.
static func fill(
	font: FontFile, scale: float, window_scale: float, edges: Array[Vector2] = [],
	edge_color: Color = Color.BLACK
) -> void:
	var line_height := roundi((CAP_HEIGHT + DESCENT + 2) * scale)
	var size := Vector2i(line_height, 0)
	var pixels := _pixels_per_cell(scale, window_scale)
	var unit := unit_of(scale, window_scale)

	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.fixed_size = line_height
	# By default the engine empties every font's cache when the window's scale changes, to
	# redraw it. It can't redraw these, so opt out; UiArt does it.
	# Setting this also empties the cache, so it has to come before the glyphs. Don't do it
	# again, or labels keep a font that is gone.
	var server := TextServerManager.get_primary_interface()
	if not is_equal_approx(server.font_get_oversampling(font.get_rids()[0]), 1.0):
		server.font_set_oversampling(font.get_rids()[0], 1.0)
	font.set_cache_ascent(0, line_height, (CAP_HEIGHT + 1) * scale)
	font.set_cache_descent(0, line_height, (DESCENT + 1) * scale)

	# All glyphs side by side, each with empty cells around it for what sticks out.
	var room := 1
	for edge: Vector2 in edges:
		room = maxi(room, 1 + ceili(maxf(absf(edge.x), absf(edge.y)) / unit))
	var width := 0
	for key: String in GLYPHS:
		width += _cells_of(key).x + room * 2
	var image := Image.create(
		width * pixels, (CAP_HEIGHT + DESCENT + room * 2) * pixels, false, Image.FORMAT_RGBA8)
	var pens: Array[Image] = []
	for i: int in range(SHADES):
		pens.append(_make_pen(pixels, 1.0 - SHADE * i / (SHADES - 1.0)))

	var start := 0
	for key: String in GLYPHS:
		var glyph := key.unicode_at(0)
		var drawn := _cells_of(key) + Vector2i.ONE * room * 2
		_draw_glyph(image, GLYPHS[key].split("/"), Vector2(start + room, room), pens, pixels)
		font.set_glyph_advance(
			0, line_height, glyph, Vector2((drawn.x - room * 2 + LETTER_GAP) * unit, 0.0))
		font.set_glyph_offset(0, size, glyph, Vector2(-room, -CAP_HEIGHT - room) * unit)
		font.set_glyph_size(0, size, glyph, Vector2(drawn) * unit)
		font.set_glyph_uv_rect(0, size, glyph, Rect2(Vector2(start, 0) * pixels, Vector2(drawn * pixels)))
		font.set_glyph_texture_idx(0, size, glyph, 0)
		start += drawn.x

	font.set_glyph_advance(0, line_height, 32, Vector2((SPACE_WIDTH + 1) * unit, 0.0))
	font.set_glyph_offset(0, size, 32, Vector2.ZERO)
	font.set_glyph_size(0, size, 32, Vector2.ZERO)
	font.set_glyph_uv_rect(0, size, 32, Rect2())
	font.set_glyph_texture_idx(0, size, 32, 0)
	if not edges.is_empty():
		image = _with_edges(image, edges, edge_color, pixels / unit)
	font.set_texture_image(0, size, 0, image)
	font.emit_changed()


## The letters with their edge below them. offsets are in interface units of so many pixels.
static func _with_edges(
	letters: Image, offsets: Array[Vector2], color: Color, unit_pixels: float
) -> Image:
	var size := letters.get_size()
	var area := Rect2i(Vector2i.ZERO, size)
	var ink := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	ink.fill(color)
	var result := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	for offset: Vector2 in offsets:
		result.blend_rect_mask(ink, letters, area, Vector2i((offset * unit_pixels).round()))
	result.blend_rect(letters, area, Vector2i.ZERO)
	return result


## Pixels of the window per cell. A window smaller than the interface has none to spare.
static func _pixels_per_cell(scale: float, window_scale: float) -> int:
	return maxi(roundi(scale * maxf(window_scale, 1.0)), 1)


## Interface units that a cell really takes up.
static func unit_of(scale: float, window_scale: float) -> float:
	return _pixels_per_cell(scale, window_scale) / maxf(window_scale, 1.0)


static func _cells_of(key: String) -> Vector2i:
	var rows: String = GLYPHS[key]
	return Vector2i(rows.get_slice("/", 0).length(), rows.get_slice_count("/"))


## A round pen of whole pixels, as wide as a cell or a little more.
static func _make_pen(pixels: int, shade: float) -> Image:
	# The same parity as a cell, so that it sits right in the middle of one.
	var half := PEN * pixels
	var side := pixels + 2 * floori(half.x - pixels * 0.5)
	var pen := Image.create(side, side, false, Image.FORMAT_RGBA8)
	for y: int in range(side):
		for x: int in range(side):
			var away := (Vector2(x, y) + Vector2.ONE * (0.5 - side * 0.5)).abs()
			# A square with its corners cut, and flatter than wide in big letters.
			if away.y < half.y and (pixels < 4 or away.x + away.y < half.x + half.y * 0.62):
				pen.set_pixel(x, y, Color(shade, shade, shade))
	return pen


## at is where its first cell goes.
static func _draw_glyph(
	image: Image, rows: PackedStringArray, at: Vector2, pens: Array[Image], pixels: int
) -> void:
	var filled := func(x: int, y: int) -> bool:
		return y >= 0 and y < rows.size() and x >= 0 and x < rows[y].length() and rows[y][x] == "#"
	for y: int in range(rows.size()):
		var pen := pens[mini(y * SHADES / CAP_HEIGHT, SHADES - 1)]
		for x: int in range(rows[y].length()):
			if not filled.call(x, y):
				continue
			var from := at + Vector2(x, y)
			_draw_stroke(image, from, from, pen, pixels)
			var right: bool = filled.call(x + 1, y)
			var below: bool = filled.call(x, y + 1)
			if right:
				_draw_stroke(image, from, from + Vector2.RIGHT, pen, pixels)
			if below:
				_draw_stroke(image, from, from + Vector2.DOWN, pen, pixels)
			# A corner is only cut where nothing goes around it.
			if filled.call(x + 1, y + 1) and not right and not below:
				_draw_stroke(image, from, from + Vector2.ONE, pen, pixels)
			if filled.call(x - 1, y + 1) and not filled.call(x - 1, y) and not below:
				_draw_stroke(image, from, from + Vector2(-1.0, 1.0), pen, pixels)
			# Feet, where an upright stroke ends by itself.
			var above: bool = filled.call(x, y - 1)
			if pixels > 2 and above != below and not right and not filled.call(x - 1, y):
				var free := y + (1 if above else -1)
				if not filled.call(x - 1, free) and not filled.call(x + 1, free):
					var reach := roundi(SERIF * pixels)
					var thick := maxi(pixels / 3, 1)
					var foot := Vector2i(from * pixels)
					image.fill_rect(Rect2i(
						foot + Vector2i(-reach, pixels - thick if above else 0),
						Vector2i(pixels + reach * 2, thick)
					), pen.get_pixel(pen.get_width() / 2, pen.get_height() / 2))


static func _draw_stroke(image: Image, from: Vector2, to: Vector2, pen: Image, pixels: int) -> void:
	var steps := maxi(int(from.distance_to(to) * pixels), 1)
	var overhang := Vector2i.ONE * ((pen.get_width() - pixels) / 2)
	for i: int in range(steps + 1):
		image.blend_rect(
			pen, Rect2i(Vector2i.ZERO, pen.get_size()),
			Vector2i((from.lerp(to, float(i) / steps) * pixels).round()) - overhang
		)
