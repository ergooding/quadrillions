## PixelFont — the interface font, drawn for this game and built at startup.
## Each glyph is a list of rows from the top of a capital letter down; "#" is a
## filled pixel. Rows past the seventh hang below the baseline.
class_name PixelFont
extends RefCounted

const CAP_HEIGHT: int = 7
const DESCENT: int = 2
const LETTER_GAP: int = 1
const SPACE_WIDTH: int = 3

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


## Build the font with each drawn pixel covering scale x scale interface units.
static func build(scale: int) -> FontFile:
	var line_height := (CAP_HEIGHT + DESCENT + 2) * scale
	var size := Vector2i(line_height, 0)

	var font := FontFile.new()
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.fixed_size = line_height
	# By default the engine empties every font's cache when the window's scale
	# changes, to redraw it sharper. These glyphs can't be redrawn, so opt out.
	# Setting this also empties the cache, so it has to come before the glyphs.
	TextServerManager.get_primary_interface().font_set_oversampling(font.get_rids()[0], 1.0)
	font.set_cache_ascent(0, line_height, (CAP_HEIGHT + 1) * scale)
	font.set_cache_descent(0, line_height, (DESCENT + 1) * scale)

	# All glyphs side by side, with a gap so neighbours never bleed.
	var width := 0
	for key: String in GLYPHS:
		width += (GLYPHS[key].get_slice("/", 0).length() + 1) * scale
	var image := Image.create(width, (CAP_HEIGHT + DESCENT) * scale, false, Image.FORMAT_RGBA8)
	image.fill(Color(1.0, 1.0, 1.0, 0.0))

	var x := 0
	for key: String in GLYPHS:
		var rows: PackedStringArray = GLYPHS[key].split("/")
		var glyph := key.unicode_at(0)
		var glyph_size := Vector2i(rows[0].length(), rows.size()) * scale
		for row: int in range(rows.size()):
			for column: int in range(rows[row].length()):
				if rows[row][column] == "#":
					image.fill_rect(
						Rect2i(x + column * scale, row * scale, scale, scale), Color.WHITE
					)
		font.set_glyph_advance(
			0, line_height, glyph, Vector2(glyph_size.x + LETTER_GAP * scale, 0.0)
		)
		font.set_glyph_offset(0, size, glyph, Vector2(0.0, -CAP_HEIGHT * scale))
		font.set_glyph_size(0, size, glyph, glyph_size)
		font.set_glyph_uv_rect(0, size, glyph, Rect2(Vector2(x, 0.0), glyph_size))
		font.set_glyph_texture_idx(0, size, glyph, 0)
		x += glyph_size.x + scale

	font.set_glyph_advance(0, line_height, 32, Vector2(SPACE_WIDTH * scale + scale, 0.0))
	font.set_glyph_offset(0, size, 32, Vector2.ZERO)
	font.set_glyph_size(0, size, 32, Vector2.ZERO)
	font.set_glyph_uv_rect(0, size, 32, Rect2())
	font.set_glyph_texture_idx(0, size, 32, 0)
	font.set_texture_image(0, size, 0, image)
	return font
