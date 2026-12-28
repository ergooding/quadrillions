// The fire, smoke and dust of an Explosion: flat balls with hard edges, like in a
// comic, that face the camera and are eaten away as they fade. Fire adds to
// what is behind it, and smoke covers it, but never so much or so long that the player
// loses sight of the fight.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, shadows_disabled, depth_draw_never, skip_vertex_transform;

#include "res://scripts/map/ground_heights.gdshaderinc"

uniform float age = 0.0;
uniform float radius = 1.0;
uniform float variation = 0.0;
uniform float smokes = 1.9;
uniform vec4 tint : source_color = vec4(1.0, 0.6, 0.2, 1.0);

varying flat vec4 puff;   // kind, a random number, how far through its life, opacity

void vertex() {
	// COLOR: where it goes, and when it starts. INSTANCE_CUSTOM: kind, random number, size.
	float kind = INSTANCE_CUSTOM.r;
	float life = kind < 0.5 ? 0.6 : (kind < 1.5 ? smokes : smokes * 0.6);
	float begins = kind < 0.5 ? COLOR.a * 0.07 : (kind < 1.5 ? 0.06 + COLOR.a * 0.15 : 0.0);
	float part = clamp((age - begins) / (life - begins), 0.0, 1.0);
	// Quick at first, and then slower and slower.
	float out_now = 1.0 - pow(1.0 - part, kind < 0.5 ? 3.0 : 5.0);
	vec3 way = COLOR.rgb * radius;
	vec3 at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float size;
	if (kind < 0.5) {
		at += mat3(MODEL_MATRIX) * (way * vec3(0.42, 0.62, 0.42)) * out_now;
		size = radius * 0.42 * mix(0.45, 1.0, out_now);
	} else if (kind < 1.5) {
		at += mat3(MODEL_MATRIX) * (way * vec3(0.5, 0.7, 0.5)) * out_now;
		at.y += part * radius * 0.7;
		size = radius * 0.34 * mix(0.6, 1.5, out_now);
	} else {
		at += mat3(MODEL_MATRIX) * way * out_now * vec3(1.05, 1.0, 1.05);
		size = radius * 0.2 * mix(0.5, 1.7, out_now);
	}
	size *= INSTANCE_CUSTOM.b * (age < begins ? 0.0 : 1.0);
	at.y += ground_height(at.xz) + size * 0.4;
	puff = vec4(kind, fract(INSTANCE_CUSTOM.g + variation), part, 1.0 - smoothstep(kind < 0.5 ? 0.35 : 0.05, 1.0, part));
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz + vec3(VERTEX.xy * size, 0.0);
}

float hash(vec2 at) {
	return fract(sin(dot(at, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = fract(at);
	part = part * part * (3.0 - 2.0 * part);
	return mix(
		mix(hash(cell), hash(cell + vec2(1.0, 0.0)), part.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), part.x), part.y);
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float middle = 1.0 - dot(at, at);
	if (middle <= 0.0) {
		discard;
	}
	vec2 spot = at * 1.6 + puff.y * 57.0 + vec2(0.0, puff.z * 1.5);
	float rough = noise(spot * 1.5) * 0.6 + noise(spot * 3.7) * 0.4;
	float solid = middle * 0.9 + rough * 0.7 - 0.25;
	float shape = step(mix(1.05, 0.42, puff.w), solid);
	// As if the sun lit it from above.
	float light = mix(0.62, 1.0, step(0.32, -at.y * 0.7 + rough * 0.6));
	if (puff.x < 0.5) {
		float heat = clamp(1.25 - puff.z * 1.5 + (rough - 0.5) * 0.9 + middle * 0.25, 0.0, 1.5);
		vec3 fire = mix(vec3(0.10, 0.035, 0.02), tint.rgb * vec3(1.5, 0.75, 0.4), step(0.35, heat));
		fire = mix(fire, vec3(3.0, 2.1, 1.0), step(0.9, heat));
		ALBEDO = fire * shape;
		ALPHA = shape * mix(0.9, 0.5, step(0.9, heat));
	} else {
		vec3 smoke = puff.x < 1.5 ? vec3(0.15, 0.135, 0.125) : vec3(0.23, 0.18, 0.125);
		// The fire shines through at first.
		smoke += tint.rgb * 0.5 * smoothstep(0.2, 0.0, puff.z) * rough;
		shape *= puff.x < 1.5 ? 0.30 : 0.32;
		ALBEDO = smoke * light * 1.5 * shape;
		ALPHA = shape;
	}
}
