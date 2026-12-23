// The ground. It is drawn much finer than the cells that the game works with: the mesh
// has DETAIL points per cell, and the colors PIXELS per cell, with ragged edges between
// kinds of ground. While the player is planning, the true cells and a grid show.
shader_type spatial;

const float DETAIL = 4.0;
const float PIXELS = 8.0;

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
varying float steepness;

void vertex() {
	// One cell is one world unit. The mesh reaches one cell over each edge of the map;
	// those points are folded down to become its sides.
	vec2 at = round((MODEL_MATRIX * vec4(VERTEX, 1.0)).xz * DETAIL) / DETAIL;
	vec2 on_map = clamp(at, vec2(0.0), vec2(map_size));
	vec3 shape = ground_shape(on_map);
	VERTEX.xz += on_map - at;
	VERTEX.y = at == on_map ? shape.x : -side_depth;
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

// Random from 0 to 1, changing smoothly over a distance of about 1.
float noise(vec2 at) {
	vec2 corner = floor(at);
	vec2 part = smoothstep(0.0, 1.0, fract(at));
	return mix(
		mix(random(corner), random(corner + vec2(1.0, 0.0)), part.x),
		mix(random(corner + vec2(0.0, 1.0)), random(corner + vec2(1.0, 1.0)), part.x), part.y
	);
}

void fragment() {
	vec2 pixel = floor(cell * PIXELS);
	vec2 fine = (pixel + 0.5) / PIXELS;
	// Take the kind of ground from a little beside, so that its edges are ragged. It
	// stays within a cell of the truth, and is exact while planning.
	vec2 beside = vec2(noise(fine * 1.1), noise(fine * 1.1 + 57.0)) - 0.5;
	beside += (vec2(noise(fine * 3.7 + 11.0), noise(fine * 3.7 + 83.0)) - 0.5) * 0.5;
	vec2 looked_up = clamp(fine + beside * (1.0 - planning), vec2(0.01), vec2(map_size - 0.01));

	float checker = mod(floor(cell.x) + floor(cell.y), 2.0) * planning;
	vec3 ground = color * mix(1.0, 1.24, checker);
	// Higher ground is lighter, which tells the levels apart from above.
	ground *= 0.80 + 0.075 * clamp(height, 0.0, 12.0);
	vec4 tint = texture(terrain_tint, looked_up / map_size);
	ground = mix(ground, tint.rgb * mix(1.0, 1.10, checker), tint.a);
	vec4 traits = texture(terrain_traits, looked_up / map_size);

	// Grain and larger patches. The grain fades where it is finer than the screen.
	float seen = clamp(1.4 - max(fwidth(cell.x), fwidth(cell.y)) * PIXELS, 0.0, 1.0);
	float grain = (random(pixel) - 0.5) * 0.34 * seen;
	float patches = (noise(fine * 0.45) + noise(fine * 1.7) * 0.6 - 0.8) * 0.30;
	ground *= 1.0 + (grain + patches) * mix(1.0, 0.25, traits.g);
	// Layers of rock where it is steep.
	float layer = step(0.5, fract(height * 1.6 + noise(fine * 0.8) * 0.8));
	ground *= mix(1.0, mix(0.78, 1.30, layer), smoothstep(0.9, 1.6, steepness));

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
