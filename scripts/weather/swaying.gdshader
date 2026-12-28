// Plants that bend with the wind, more the higher up. Their shadows bend along.
shader_type spatial;
render_mode cull_disabled;

#include "res://scripts/weather/weather.gdshaderinc"
#include "res://scripts/effects/cel.gdshaderinc"

// A model from art/ has its own colors, as their square roots; see building.gdshader.
uniform vec4 color : source_color = vec4(1.0);
// For the parts of a model that take after the ground, such as grass.
uniform vec3 ground_tint = vec3(1.0);
// How high above the ground the middle of the mesh is, in the mesh's own units.
uniform float middle_height = 0.0;
// How far a point one unit up moves, for each cell per second of wind.
uniform float bend = 0.018;

// The same as in building.gdshader.
uniform sampler2DArray skins : filter_nearest_mipmap, repeat_enable;

varying vec2 tile;
varying flat float skin_of;
varying float shade;
varying float is_ground;

void vertex() {
	vec2 at = MODEL_MATRIX[3].xz;
	vec2 wind = weather_at(at).ba;
	float speed = length(wind);
	// Every plant swings in its own rhythm, and faster in strong wind.
	float rhythm = fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453) * TAU;
	float swing = sin(weather_time * 2.6 + rhythm) * 0.40 + sin(weather_time * 4.3 + rhythm * 1.7) * 0.18;
	vec2 push = wind * (gust(at) + swing);
	push += vec2(-wind.y, wind.x) * 0.25 * sin(weather_time * 1.9 + rhythm * 2.3);
	// No two plants have quite the same color.
	shade = 0.80 + 0.40 * rhythm / TAU;
	is_ground = UV2.x;
	tile = CUSTOM0.xy;
	skin_of = floor(COLOR.a * 255.0 + 0.5);
	float height = max(VERTEX.y + middle_height, 0.0);
	vec2 offset = push * bend * height * height;
	// From the world to the mesh. It is only turned and scaled evenly.
	mat3 placed = mat3(MODEL_MATRIX);
	float size = max(dot(placed[0], placed[0]), 0.0001);
	// A bent plant is also a little lower.
	float drop = -dot(offset, offset) * 0.35;
	VERTEX += (vec3(offset.x, drop, offset.y) * placed) / size * sqrt(size);
}

void fragment() {
	ALBEDO = color.rgb * COLOR.rgb * COLOR.rgb * shade * mix(vec3(1.0), ground_tint, is_ground);
	if (skin_of < 250.0) {
		ALBEDO *= texture(skins, vec3(tile, skin_of)).rgb * 2.0;
	}
	// Blades of grass are lit like the ground they stand on.
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, is_ground));
	ALBEDO = vivid(ALBEDO, 1.15) * 1.1;
	// Grass gets no outlines, or a meadow would be all lines.
	ROUGHNESS = mix(OUTLINED, 1.0, step(0.5, is_ground));
	SPECULAR = 0.1;
}
