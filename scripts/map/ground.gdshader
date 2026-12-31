// The ground. It is drawn much finer than the cells that the game works with: the mesh
// has DETAIL points per cell, and the colors PIXELS per cell, with ragged edges between
// kinds of ground. Every color is worked out for a whole such pixel, with hard steps instead of
// blends, so that nothing looks smoothed. Water moves with the wind. While the player is planning, the true cells and a grid show.
// Water keeps its look then, and lines along the cells show where it really begins and gets too deep.
shader_type spatial;

const float DETAIL = 4.0;
const float PIXELS = 16.0;

// Linear colors, so they look lighter on screen than the numbers suggest.
uniform vec3 color = vec3(0.040, 0.073, 0.027);
uniform vec3 line_color = vec3(0.34, 0.57, 0.26);
// 0 = just looking, 1 = planning.
uniform float planning = 0.0;
// Every this many cells, a line is drawn stronger.
uniform float major_every = 8.0;
// 0 = nothing is being placed, 1 = something is.
uniform float placing = 0.0;
// One pixel per cell: 1 where the player can build, and about a half where it will be possible
// once planned buildings stand. See BuildAreaPreview.
uniform sampler2D build_area : filter_nearest, repeat_disable, hint_default_white;
uniform vec3 area_color = vec3(0.10, 0.62, 0.80);

// One pixel per cell: the terrain's tint, and in the second one how strongly it
// pushes downhill (red), whether it is water (green), and how much of it is puddles
// (blue) and loose stones (alpha).
uniform sampler2D terrain_tint : source_color, filter_nearest, hint_default_transparent;
uniform sampler2D terrain_traits : filter_nearest, hint_default_black;
// Cells to the nearest shore, above 0 in water.
uniform sampler2D shore : filter_linear, repeat_disable, hint_default_black;
// The world's tint of what grows on the ground.
uniform vec3 ground_tint = vec3(1.0);
uniform float map_size = 64.0;
// Units wade through water up to this deep. It gets one deeper with every cell.
uniform float wadeable = 2.0;
// How far below its shore a lake lies. It is only a look. Terrain.WATER_DROP sets it.
uniform float water_drop = 0.30;
// How far down the sides of the map go.
uniform float side_depth = 8.0;
// What to multiply the colors of the ground with, half being 1. See GROUNDS in art/textures.py.
uniform sampler2DArray painted : filter_nearest_mipmap, repeat_enable;
const float GRASS = 0.0;
const float DRY = 1.0;
const float SOIL = 2.0;
const float CLIFF = 3.0;
// Cells that a tile covers.
const float TILE = 16.0;

// The lines that show the true water while planning, and how much darker deep cells are.
const vec3 SHORE_LINE = vec3(0.62, 0.80, 0.74);
const vec3 DEEP_LINE = vec3(0.020, 0.300, 0.620);
const float DEEP_SHADE = 0.45;

#include "res://scripts/map/ground_heights.gdshaderinc"
#include "res://scripts/weather/weather.gdshaderinc"
#include "res://scripts/effects/crowd_shade.gdshaderinc"
#include "res://scripts/effects/fluid.gdshaderinc"
// How rough the light finds the ground. ROUGHNESS itself stays at 1, or Outlines would take wet ground
// and water for models, and paint them black where they are seen from low down.
varying float dullness;
#define CEL_ROUGHNESS dullness
#include "res://scripts/effects/cel.gdshaderinc"

varying vec2 cell;
varying float height;
varying float steepness;

float shore_at(vec2 at) {
	// The average of a few spots rounds off the corners of the cells.
	float sum = textureLod(shore, at / map_size, 0.0).r * 2.0;
	sum += textureLod(shore, (at + vec2(0.9, 0.35)) / map_size, 0.0).r;
	sum += textureLod(shore, (at + vec2(-0.35, 0.9)) / map_size, 0.0).r;
	sum += textureLod(shore, (at + vec2(-0.9, -0.35)) / map_size, 0.0).r;
	sum += textureLod(shore, (at + vec2(0.35, -0.9)) / map_size, 0.0).r;
	return sum / 6.0;
}

// How far down the bank of a lake the ground is.
float bank(vec2 at) {
	return water_drop * smoothstep(-0.15, 0.45, shore_at(at));
}

void vertex() {
	// One cell is one world unit. The mesh reaches one cell over each edge of the map;
	// those points are folded down to become its sides.
	vec2 at = round((MODEL_MATRIX * vec4(VERTEX, 1.0)).xz * DETAIL) / DETAIL;
	vec2 on_map = clamp(at, vec2(0.0), vec2(map_size));
	vec3 shape = ground_shape(on_map);
	VERTEX.xz += on_map - at;
	VERTEX.y = at == on_map ? shape.x - bank(on_map) : -side_depth;
	if (shore_at(on_map) > -1.0) {
		shape.y -= (bank(on_map + vec2(0.2, 0.0)) - bank(on_map - vec2(0.2, 0.0))) / 0.4;
		shape.z -= (bank(on_map + vec2(0.0, 0.2)) - bank(on_map - vec2(0.0, 0.2))) / 0.4;
	}
	cell = on_map;
	height = VERTEX.y;
	steepness = length(shape.yz);
	NORMAL = normalize(vec3(-shape.y, 1.0, -shape.z));
}

// How much of this pixel is covered by grid lines of a width in cells. Lines
// thinner than a pixel fade instead of flickering.
float lines(vec2 at, float width) {
	vec2 pixel = fwidth(at);
	vec2 drawn = max(vec2(width), pixel);
	vec2 distance_to_line = abs(fract(at - 0.5) - 0.5);
	vec2 cover = smoothstep(drawn * 0.5 + pixel, drawn * 0.5, distance_to_line);
	cover *= clamp(width / drawn, 0.0, 1.0);
	return max(cover.x, cover.y);
}

float random(vec2 at) {
	vec3 p = fract(vec3(at.xyx) * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

// A value from 0 to 1 in so many hard steps. The grain of each pixel scatters the edges.
float stepped(float value, float steps, float grain) {
	return clamp(floor(value * steps + 0.5 + (grain - 0.5) * 0.7) / steps, 0.0, 1.0);
}

// Random from 0 to 1, changing smoothly over a distance of about 1.
float noise(vec2 at) {
	vec2 corner = floor(at);
	vec2 part = smoothstep(0.0, 1.0, fract(at));
	return mix(
		mix(random(corner), random(corner + vec2(1.0, 0.0)), part.x),
		mix(random(corner + vec2(0.0, 1.0)), random(corner + vec2(1.0, 1.0)), part.x), part.y
	);
}

// Loose stones: how far a spot is from the edge of its stone, and a number for the stone.
vec2 stones_at(vec2 at) {
	vec2 corner = floor(at);
	float nearest = 9.0;
	float second = 9.0;
	float which = 0.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 other = corner + vec2(float(x), float(y));
			vec2 middle = other + 0.15 + 0.7 * vec2(random(other), random(other + 31.7));
			float away = distance(at, middle);
			if (away < nearest) {
				second = nearest;
				nearest = away;
				which = random(other + 7.3);
			} else {
				second = min(second, away);
			}
		}
	}
	return vec2(second - nearest, which);
}

// Waves, as how high the water is. They run with the wind.
float waves(vec2 at) {
	vec2 run = weather_drift * 0.35 + vec2(0.10, 0.06) * weather_time;
	return noise((at - run) * 1.3) * 0.5 + noise((at - run * 1.4) * vec2(2.9, 2.3) + 40.0) * 0.3
		+ noise((at + run * 0.4) * 5.3 + 90.0) * 0.2;
}

// How far into the building area a cell is: 0 outside, 1 planned, 2 inside. Off the map counts
// as inside, so that no line runs along the edge.
float area_at(vec2 at) {
	if (at.x < 0.0 || at.y < 0.0 || at.x >= map_size || at.y >= map_size) {
		return 2.0;
	}
	return round(texelFetch(build_area, ivec2(floor(at)), 0).r * 2.0);
}

// The line around the building area, which follows the edges of the cells.
float area_line(vec2 at) {
	float here = area_at(at);
	float width = max(0.10, 1.5 * max(fwidth(at.x), fwidth(at.y)));
	vec2 part = fract(at);
	float line = step(part.x, width) * step(0.5, here - area_at(at - vec2(1.0, 0.0)));
	line = max(line, step(1.0 - part.x, width) * step(0.5, here - area_at(at + vec2(1.0, 0.0))));
	line = max(line, step(part.y, width) * step(0.5, here - area_at(at - vec2(0.0, 1.0))));
	return max(line, step(1.0 - part.y, width) * step(0.5, here - area_at(at + vec2(0.0, 1.0))));
}

// What a cell is for somebody who walks: 0 land, 1 water to wade through, 2 water that is too deep.
float water_level_at(vec2 at) {
	float depth = texelFetch(shore, ivec2(clamp(at, vec2(0.0), vec2(map_size - 1.0))), 0).r;
	return step(0.0, depth) + step(wadeable + 0.01, depth + 0.5);
}

// The lines along the edges of the cells where water begins (x) and where it gets too deep (y).
// Both are drawn on the deeper side.
vec2 water_lines(vec2 at) {
	float here = water_level_at(at);
	if (here < 0.5) {
		return vec2(0.0);
	}
	float width = max(0.07, 1.3 * max(fwidth(at.x), fwidth(at.y)));
	vec2 part = fract(at);
	vec4 near = step(vec4(part.x, 1.0 - part.x, part.y, 1.0 - part.y), vec4(width));
	vec4 around = vec4(water_level_at(at - vec2(1.0, 0.0)), water_level_at(at + vec2(1.0, 0.0)),
		water_level_at(at - vec2(0.0, 1.0)), water_level_at(at + vec2(0.0, 1.0)));
	vec4 begins = near * step(around, vec4(0.5));
	vec4 deepens = near * step(around, vec4(1.5)) * step(1.5, here);
	return vec2(max(max(begins.x, begins.y), max(begins.z, begins.w)),
		max(max(deepens.x, deepens.y), max(deepens.z, deepens.w)));
}

// The gradients come from the smooth position, as the one in pixels jumps.
vec3 paint(float which, vec2 at, vec2 across, vec2 down) {
	return textureGrad(painted, vec3(at / TILE, which), across / TILE, down / TILE).rgb * 2.0;
}

void fragment() {
	vec2 across = dFdx(cell);
	vec2 down = dFdy(cell);
	vec2 pixel = floor(cell * PIXELS);
	vec2 fine = (pixel + 0.5) / PIXELS;
	// Take the kind of ground from a little beside, so that its edges are ragged. It
	// stays within a cell of the truth, and is exact while planning.
	vec2 beside = vec2(noise(fine * 1.1), noise(fine * 1.1 + 57.0)) - 0.5;
	beside += (vec2(noise(fine * 3.7 + 11.0), noise(fine * 3.7 + 83.0)) - 0.5) * 0.5;
	vec2 looked_up = clamp(fine + beside * (1.0 - planning), vec2(0.01), vec2(map_size - 0.01));
	vec4 tint = texture(terrain_tint, looked_up / map_size);
	vec4 traits = texture(terrain_traits, looked_up / map_size);
	// A number of its own for every pixel, to scatter the steps between two colors.
	float grain = random(pixel + 0.5);
	// Water has its own edge. What is ragged into it, or out of it, is its shore.
	float in_water = shore_at(fine) + (noise(fine * 0.8 + 3.0) - 0.5) * 0.45;
	float is_water = step(0.14 + 0.06 * noise(fine * 4.0), in_water);
	float is_shore = step(-0.45, in_water + (noise(fine * 2.6) - 0.5) * 0.7 + (grain - 0.5) * 0.12);
	tint.a *= 1.0 - traits.g;
	traits.r *= 1.0 - traits.g;

	float checker = mod(floor(cell.x) + floor(cell.y), 2.0) * planning;
	// Details fade where they are finer than the screen.
	float pixels_seen = max(fwidth(cell.x), fwidth(cell.y));
	float seen = clamp(1.4 - pixels_seen * PIXELS, 0.0, 1.0);
	float stones_seen = clamp(1.6 - pixels_seen * 5.0, 0.0, 1.0);
	vec3 bump = vec3(0.0);
	float gloss = 0.0;

	// Grass: patches that are lush, dry or worn down to the soil.
	float lush = noise(fine * 0.23) * 0.6 + noise(fine * 0.9 + 19.0) * 0.4;
	float worn = step(0.71 + (grain - 0.5) * 0.07, noise(fine * 0.38 + 71.0) * 0.65 + noise(fine * 2.3 + 5.0) * 0.35);
	lush = stepped(smoothstep(0.25, 0.75, lush), 5.0, grain);
	vec3 ground = color * ground_tint * mix(vec3(0.72, 0.86, 0.90), vec3(1.55, 1.22, 0.95), lush);
	ground = mix(ground, vec3(0.092, 0.066, 0.040) * ground_tint, worn * 0.65);
	// Every patch has its own part of the tile, so that nobody sees it repeat.
	vec2 spot = cell + floor(vec2(random(vec2(lush, 1.0)), random(vec2(lush, 2.0))) * 512.0) / 32.0;
	vec3 soil = paint(SOIL, cell, across, down);
	ground *= worn > 0.5 ? soil : paint(lush > 0.5 ? DRY : GRASS, spot, across, down);
	// Higher ground is lighter, which tells the levels apart from above.
	float higher = 0.80 + 0.075 * clamp(height, 0.0, 12.0);
	ground *= higher * mix(1.0, 1.24, checker);

	// The other kinds of ground, with grain and larger patches.
	vec3 other = tint.rgb * mix(1.0, 1.10, checker);
	other *= soil;
	other *= 1.0 + (stepped((noise(fine * 0.45) + noise(fine * 1.7) * 0.6) / 1.6, 6.0, grain) * 1.6 - 0.8) * 0.30;
	ground = mix(ground, other, tint.a);

	// Loose stones, in two sizes.
	if (traits.a > 0.0 && stones_seen > 0.0) {
		vec2 big = stones_at(fine * 2.7);
		vec2 small = stones_at(fine * 6.1 + 13.0);
		float has_big = step(1.0 - traits.a * 0.45, big.y) * step(0.08, big.x);
		float has_small = step(1.0 - traits.a * 0.7, small.y) * step(0.10, small.x);
		float has = max(has_big, has_small) * stones_seen;
		float which = mix(small.y, big.y, has_big);
		ground *= 1.0 - 0.22 * stones_seen * traits.a * (1.0 - has);
		ground = mix(ground, ground * 1.12 + vec3(0.034, 0.031, 0.028) * (0.3 + fract(which * 17.0)), has);
		bump += vec3(fract(which * 31.0) - 0.5, 0.0, fract(which * 57.0) - 0.5) * 0.5 * has;
	}

	// Rock in layers where it is steep, broken by cracks.
	float rocky = step(1.25 + (grain - 0.5) * 0.3, steepness);
	if (rocky > 0.0) {
		// Pixels on a steep side are measured along its height too.
		float tall = (floor(height * PIXELS) + 0.5) / PIXELS;
		float level = tall * 1.5 + noise(fine * 0.7) * 1.1;
		float layer = fract(level);
		float which = random(vec2(floor(level), 4.0));
		vec3 rock = mix(vec3(0.090, 0.075, 0.069), vec3(0.135, 0.115, 0.099), which);
		// Laid on from the side that it faces.
		vec3 faces = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		bool is_side = abs(faces.x) > abs(faces.z);
		rock *= paint(CLIFF, vec2(is_side ? cell.y : cell.x, -height),
			vec2(is_side ? across.y : across.x, dFdx(height)), vec2(is_side ? down.y : down.x, dFdy(height)));
		ground = mix(ground, rock * mix(1.0, higher, 0.5), rocky);
		bump.y += (smoothstep(0.75, 1.0, layer) * 1.4 - smoothstep(0.25, 0.0, layer) * 0.5) * rocky;
	}

	// Puddles, with a dark, wet edge.
	float puddle = 0.0;
	if (traits.b > 0.0) {
		float deep = noise(fine * 0.9 + 33.0) * 0.6 + noise(fine * 2.6 + 9.0) * 0.4;
		float edge = 1.0 - traits.b;
		ground *= mix(1.0, 0.55, step(edge - 0.09 + (grain - 0.5) * 0.06, deep));
		puddle = step(edge, deep);
	}

	// Chevrons that point downhill where enemies are pushed that way.
	ivec2 corner = ivec2(floor(cell));
	float across_x = corner_height(corner + ivec2(1, 0)) - corner_height(corner + ivec2(0, 1));
	float across_y = corner_height(corner + ivec2(1, 1)) - corner_height(corner);
	vec2 downhill = -vec2(across_y + across_x, across_y - across_x) * 0.5;
	if (traits.r > 1.5 && dot(downhill, downhill) > 0.01) {
		downhill = normalize(downhill);
		// Eight directions, so that the pattern goes on from cell to cell.
		float turn = round(atan(downhill.y, downhill.x) / 0.7853982) * 0.7853982;
		downhill = vec2(cos(turn), sin(turn));
		float across = abs(fract(dot(fine, vec2(-downhill.y, downhill.x)) * 0.5) - 0.5) * 2.0;
		float stripe = fract(dot(fine, downhill) * 0.6 + across * 0.6);
		ground *= mix(1.0, 1.18, step(0.74, stripe));
	}
	// The shore is sand, which is dark where it is wet.
	vec3 sand = vec3(0.150, 0.118, 0.075) * (0.85 + 0.3 * noise(fine * 5.0) + (random(pixel) - 0.5) * 0.25 * seen);
	ground = mix(ground, sand * mix(1.0, 0.50, step(-0.04, in_water)), is_shore);

	// Rain makes everything darker and a little shiny.
	float rain = weather_at(cell).g;
	ground *= 1.0 - 0.22 * rain;
	gloss = 0.25 * rain;

	float water = max(is_water, puddle * (1.0 - is_shore));
	if (water > 0.0) {
		float here = waves(fine);
		vec2 slope = vec2(waves(fine + vec2(0.08, 0.0)), waves(fine + vec2(0.0, 0.08))) - here;
		float wind = length(weather_at(cell).ba);
		float strength = mix(0.25, clamp(0.5 + wind * 0.12, 0.5, 1.6), is_water);
		vec3 depths = texture(terrain_tint, clamp(cell, vec2(0.01), vec2(map_size - 0.01)) / map_size).rgb;
		// Shallow by the shore, and deep further out.
		float deep = stepped(smoothstep(0.1, 2.6, in_water + (noise(fine * 0.8) - 0.5) * 0.8), 6.0, grain);
		vec3 lake = mix(vec3(0.060, 0.170, 0.150), depths, deep);
		lake *= 0.85 + 0.35 * here;
		// While planning, the cells that units can't wade through are a little darker.
		lake *= 1.0 - DEEP_SHADE * planning * step(1.5, water_level_at(cell));
		// Crests catch the light.
		lake += vec3(0.05, 0.09, 0.10) * step(0.72, here) * clamp(wind * 0.25, 0.2, 1.0);
		// Foam, which washes up and down the shore.
		float wash = 0.22 + 0.07 * sin(weather_time * 1.1 + noise(fine * 0.6) * 9.0);
		float foam = step(in_water, wash + 0.06 - (noise(fine * 5.0 + weather_time * 0.2) - 0.5) * 0.18);
		foam = max(foam, 0.6 * step(abs(in_water - wash - 0.32 - (noise(fine * 1.7) - 0.5) * 0.35), 0.03));
		lake = mix(lake, vec3(0.42, 0.52, 0.50), foam * 0.7);
		vec3 pool = vec3(0.022, 0.040, 0.042) * (0.8 + 0.5 * here);
		vec3 surface = mix(pool, lake, is_water);
		// Rings where drops fall.
		if (rain > 0.05 && seen > 0.0) {
			vec2 spot = floor(fine * 3.0);
			float beat = weather_time * 1.4 + random(spot) * 7.0;
			vec2 middle = 0.3 + 0.4 * vec2(random(spot + floor(beat)), random(spot + floor(beat) + 5.0));
			float ring = abs(distance(fract(fine * 3.0), middle) - fract(beat) * 0.3);
			surface += vec3(0.10, 0.13, 0.13) * step(ring, 0.06) * (1.0 - fract(beat)) * rain * seen;
		}
		ground = mix(ground, surface, water);
		bump = mix(bump, vec3(-slope.x, 0.0, -slope.y) * 1.6 * strength, water);
		gloss = mix(gloss, 0.80, water);
		// Its surface is level.
		NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, water));
	}
	// What fights left. It hides less while the player is planning.
	vec4 fluid = fluid_at(fine);
	float ragged = 0.0022 + 0.0060 * noise(fine * 3.1 + 21.0) + 0.0020 * noise(fine * 8.0);
	if (fluid.a > ragged) {
		float shown_of = mix(1.0, 0.45, planning);
		// Thin and old it is a stain. From here on it is a wet layer.
		float layer = step(0.0085 + 0.0045 * noise(fine * 2.3 + 60.0), fluid.a);
		float thick = stepped(clamp((fluid.a - 0.006) * 11.0, 0.0, 1.0), 6.0, grain);
		vec3 wet = fluid_color(fluid.rgb, thick);
		wet *= mix(1.0, 0.72, step(fluid.a, ragged * 1.5) * layer);
		vec3 stained = ground * mix(vec3(1.0), fluid.rgb, 0.75) * 0.62 + wet * 0.18;
		vec3 covered = mix(stained, wet, layer * mix(0.90, 0.55, is_water));
		ground = mix(ground, covered, shown_of);
		// It bulges at its edges and trembles a little where it is deep.
		vec2 leans = vec2(
			fluid_at(fine + vec2(0.14, 0.0)).a - fluid_at(fine - vec2(0.14, 0.0)).a,
			fluid_at(fine + vec2(0.0, 0.14)).a - fluid_at(fine - vec2(0.0, 0.14)).a);
		vec2 lumps = vec2(noise(fine * 3.4 + weather_time * 0.25), noise(fine * 3.4 + 50.0 - weather_time * 0.21)) - 0.5;
		bump = mix(bump, vec3(-leans.x * 13.0 + lumps.x * 0.55, 0.0, -leans.y * 13.0 + lumps.y * 0.55), layer * shown_of);
		gloss = max(gloss, layer * 0.86 * shown_of);
		// The sky in it, in hard patches that slide as one looks around, and a bright line where it
		// bulges towards the light.
		vec3 seen = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
		float sheen = noise((fine + seen.xz * 1.6) * vec2(1.5, 2.3) + lumps * 1.8 + 12.0);
		float deep_enough = clamp((fluid.a - 0.010) * 45.0, 0.0, 1.0);
		// Thin and curved, as in a comic: whole patches of it looked like milk.
		float lit = step(abs(sheen - 0.66), 0.012 + 0.020 * deep_enough) * step(0.5, noise(fine * 0.9 + 31.0));
		lit += step(0.012, dot(leans, vec2(0.6, 0.8))) * 0.3;
		ground += (vec3(0.10) + fluid.rgb * 0.30) * min(lit, 1.0) * layer * shown_of * (0.35 + 0.65 * deep_enough);
	}
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(bump, 0.0)).xyz);
	if (cell.x <= 0.0 || cell.y <= 0.0 || cell.x >= map_size || cell.y >= map_size) {
		ground = vec3(0.03, 0.028, 0.025);
	}
	ground *= stepped(crowd_light(fine, 0.0), 6.0, grain);
	float line = lines(cell, 0.04) * 0.30;
	line = max(line, lines(cell / major_every, 0.08 / major_every) * 0.60);
	vec3 shown = mix(ground, line_color, line * planning);
	if (planning > 0.0) {
		vec2 edges = water_lines(cell);
		shown = mix(shown, DEEP_LINE, edges.y * 0.80 * planning);
		shown = mix(shown, SHORE_LINE, edges.x * 0.85 * planning);
	}
	if (planning > 0.0 || placing > 0.0) {
		float area = area_at(clamp(cell, vec2(0.01), vec2(map_size - 0.01)));
		vec3 dimmed = mix(vec3(dot(shown, vec3(0.3, 0.5, 0.2))), shown, 0.35) * 0.38;
		shown = mix(shown, dimmed, placing * step(area, 0.5));
		shown = mix(shown, area_color, placing * 0.22 * step(abs(area - 1.0), 0.25));
		shown = mix(shown, area_color, area_line(cell) * max(planning, placing) * 0.85);
	}
	ALBEDO = vivid(shown, 1.12) * 1.1;
	dullness = 1.0 - gloss;
	ROUGHNESS = 1.0;
	SPECULAR = mix(0.1, 0.5, max(water, gloss));
}
