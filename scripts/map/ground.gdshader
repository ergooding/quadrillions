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

// One pixel per cell: the terrain's tint, and which way is downhill if it slides.
uniform sampler2D terrain_tint : source_color, filter_nearest, hint_default_transparent;
uniform sampler2D terrain_downhill : filter_nearest, hint_default_black;
uniform float map_size = 64.0;

varying vec2 cell;

void vertex() {
	// One cell is one world unit.
	cell = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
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
	vec4 tint = texture(terrain_tint, cell / map_size);
	ground = mix(ground, tint.rgb * mix(1.0, 1.10, checker), tint.a);
	// Chevrons that point downhill.
	vec2 downhill = texture(terrain_downhill, cell / map_size).rg;
	if (dot(downhill, downhill) > 0.1) {
		float across = abs(fract(dot(cell, vec2(-downhill.y, downhill.x)) * 0.5) - 0.5) * 2.0;
		float stripe = fract(dot(cell, downhill) * 0.6 + across * 0.6);
		ground *= mix(1.0, 1.5, smoothstep(0.70, 0.78, stripe));
	}
	float line = lines(cell, 0.04) * 0.30;
	line = max(line, lines(cell / major_every, 0.08 / major_every) * 0.60);
	ALBEDO = mix(ground, line_color, line * planning);
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
