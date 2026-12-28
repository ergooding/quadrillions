// What an Explosion does to the ground: the glow of the flash, a ring that runs outwards,
// and a scorched spot that fades. It is only a look.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, shadows_disabled, depth_draw_never, skip_vertex_transform;

#include "res://scripts/map/ground_heights.gdshaderinc"

uniform float age = 0.0;
uniform float variation = 0.0;
uniform float scorched = 14.0;
uniform vec4 tint : source_color = vec4(1.0, 0.6, 0.2, 1.0);

const float RING_TIME = 0.4;
// The spot is this many times as wide as the explosion reaches.
const float WIDTH = 1.5;

varying vec2 at;

void vertex() {
	at = VERTEX.xz * WIDTH;
	vec4 world = MODEL_MATRIX * vec4(VERTEX, 1.0);
	world.y += ground_height(world.xz) + 0.05;
	VERTEX = (VIEW_MATRIX * world).xyz;
}

void fragment() {
	float away = length(at);
	float turn = atan(at.y, at.x) + variation * 40.0;
	// Streaks that run outwards.
	float edge = 0.5 + 0.07 * sin(turn * 5.0) + 0.05 * sin(turn * 11.0 + 2.0) + 0.04 * sin(turn * 23.0);
	float burnt = (1.0 - smoothstep(edge * 0.35, edge * 1.15, away)) * 0.8
		* (1.0 - smoothstep(scorched * 0.5, scorched, age)) * smoothstep(0.0, 0.08, age);
	float part = clamp(age / RING_TIME, 0.0, 1.0);
	float front = (1.0 - pow(1.0 - part, 2.0)) * 1.25;
	float ring = smoothstep(front - 0.32, front, away) * (1.0 - smoothstep(front, front + 0.05, away))
		* (1.0 - part);
	float flash = (1.0 - smoothstep(0.0, 1.3, away)) * pow(max(1.0 - age / 0.3, 0.0), 2.0);
	float embers = burnt * smoothstep(1.6, 0.0, age);
	vec3 hot = mix(tint.rgb, vec3(1.0, 0.75, 0.4), 0.5);
	ALBEDO = vec3(0.012, 0.010, 0.009) * burnt + hot * (ring * 1.2 + flash * 2.0)
		+ vec3(0.9, 0.22, 0.04) * embers * 0.35;
	ALPHA = clamp(burnt + ring * 0.25, 0.0, 1.0);
}
