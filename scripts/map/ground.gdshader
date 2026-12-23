// The ground, with the build grid drawn on it: a faint checkerboard at all times,
// and lines around every cell while the player is planning.
shader_type spatial;

// Linear colors, so they look lighter on screen than the numbers suggest.
uniform vec3 color = vec3(0.040, 0.073, 0.027);
uniform vec3 line_color = vec3(0.34, 0.57, 0.26);
// 0 = just looking, 1 = planning.
uniform float planning = 0.0;
// Every this many cells, a line is drawn stronger.
uniform float major_every = 8.0;

// One pixel per cell: the terrain's tint, and in the second one how strongly it
// pushes downhill (red), and whether it is water (green).
uniform sampler2D terrain_tint : source_color, filter_nearest, hint_default_transparent;
uniform sampler2D terrain_traits : filter_nearest, hint_default_black;
uniform float map_size = 64.0;
// How far down the sides of the map go.
uniform float side_depth = 8.0;

#include "res://scripts/map/ground_heights.gdshaderinc"

varying vec2 cell;
varying float height;

void vertex() {
	// One cell is one world unit. The mesh reaches one cell over each edge of the map;
	// those points are folded down to become its sides.
	vec2 at = round((MODEL_MATRIX * vec4(VERTEX, 1.0)).xz);
	vec2 on_map = clamp(at, vec2(0.0), vec2(map_size));
	VERTEX.xz += on_map - at;
	VERTEX.y = at == on_map ? corner_height(ivec2(on_map)) : -side_depth;
	cell = on_map;
	height = VERTEX.y;
	ivec2 c = ivec2(on_map);
	NORMAL = normalize(vec3(
		corner_height(c - ivec2(1, 0)) - corner_height(c + ivec2(1, 0)), 2.0,
		corner_height(c - ivec2(0, 1)) - corner_height(c + ivec2(0, 1))
	));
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

void fragment() {
	float checker = mod(floor(cell.x) + floor(cell.y), 2.0);
	vec3 ground = color * mix(1.0, 1.0 + 0.14 + 0.10 * planning, checker);
	// Higher ground is lighter, which tells the levels apart from above.
	ground *= 0.75 + 0.07 * clamp(height, 0.0, 12.0);
	vec4 tint = texture(terrain_tint, cell / map_size);
	ground = mix(ground, tint.rgb * mix(1.0, 1.10, checker), tint.a);
	vec4 traits = texture(terrain_traits, cell / map_size);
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
		float across = abs(fract(dot(cell, vec2(-downhill.y, downhill.x)) * 0.5) - 0.5) * 2.0;
		float stripe = fract(dot(cell, downhill) * 0.6 + across * 0.6);
		ground *= mix(1.0, 1.18, smoothstep(0.70, 0.78, stripe));
	}
	if (cell.x <= 0.0 || cell.y <= 0.0 || cell.x >= map_size || cell.y >= map_size) {
		ground = vec3(0.03, 0.028, 0.025);
	}
	float line = lines(cell, 0.04) * 0.30;
	line = max(line, lines(cell / major_every, 0.08 / major_every) * 0.60);
	ALBEDO = mix(ground, line_color, line * planning);
	ROUGHNESS = mix(1.0, 0.25, traits.g);
	SPECULAR = mix(0.1, 0.5, traits.g);
}
