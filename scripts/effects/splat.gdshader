// What is left on the ground of a small native that burst; see Splats. The second column of
// an instance isn't a real one: it holds when it burst, how long that shows, and a random
// number. The third is the way it was hit.
shader_type spatial;
render_mode blend_mix, shadows_disabled, depth_draw_never, skip_vertex_transform, cull_disabled;

#include "res://scripts/map/ground_heights.gdshaderinc"

uniform float now = 0.0;

varying vec2 at;
varying flat vec3 bit;   // how old in seconds, how far through its life, a random number
varying flat vec3 tint;

void vertex() {
	vec3 times = MODEL_MATRIX[1].xyz;
	float age = now - times.x;
	bit = vec3(age, age / max(times.y, 0.001), times.z);
	tint = COLOR.rgb;
	at = VERTEX.xz;
	if (times.y <= 0.0 || age >= times.y) {
		VERTEX = vec3(0.0, 0.0, 1000.0);   // behind the camera
	} else {
		// It shoots out and stops.
		float grown = mix(0.35, 1.0, 1.0 - pow(1.0 - clamp(age / 0.16, 0.0, 1.0), 3.0));
		vec3 world = MODEL_MATRIX[3].xyz + (MODEL_MATRIX[0].xyz * at.x + MODEL_MATRIX[2].xyz * at.y) * grown;
		world.y = ground_height(world.xz) + 0.045 + 0.01 * times.z;
		VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}

float drop(vec2 middle, float size) {
	return size - length(at - middle);
}

void fragment() {
	vec2 from = at + vec2(0.0, 0.25);
	float turn = atan(from.x, from.y);
	float seed = bit.z * 40.0;
	// A puddle with uneven arms, longest ahead.
	float arms = 0.34 + 0.09 * sin(turn * 3.0 + seed) + 0.10 * sin(turn * 7.0 + seed * 2.3)
		+ 0.05 * sin(turn * 13.0 + seed * 5.1) + 0.14 * max(cos(turn), 0.0);
	float shape = arms - length(from);
	// Drops that flew further.
	for (int i = 0; i < 6; i++) {
		float n = seed + float(i) * 7.7;
		vec2 middle = vec2(sin(n * 3.1) * 0.6, 0.15 + 0.7 * fract(sin(n) * 91.7));
		shape = max(shape, drop(middle, 0.04 + 0.08 * fract(sin(n * 1.7) * 57.3)));
	}
	float cover = step(0.02, shape);
	float dry = smoothstep(0.3, 3.0, bit.x);
	// Thick in the middle, and wet at first.
	ALBEDO = tint * mix(1.0, 0.4, dry) * mix(0.55, 1.0, smoothstep(0.0, 0.2, shape));
	ROUGHNESS = mix(0.15, 0.9, dry);
	SPECULAR = 0.6;
	ALPHA = cover * 0.92 * (1.0 - smoothstep(0.55, 1.0, bit.y));
}
