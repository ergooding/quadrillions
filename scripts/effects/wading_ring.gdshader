// A ring on shallow water around a step of somebody who wades; see Wading. The first two columns of
// an instance aren't real ones: they hold how wide it gets, how wide it begins and how clearly it
// shows, and when it began, how long it lasts and a random number.
shader_type spatial;
render_mode blend_mix, shadows_disabled, depth_draw_never, skip_vertex_transform, cull_disabled;

#include "res://scripts/map/ground_heights.gdshaderinc"

// The same pixels as those of the ground.
const float PIXELS = 16.0;

uniform float now = 0.0;
uniform sampler2D shore : filter_linear, repeat_disable, hint_default_black;
uniform float water_drop = 0.30;

varying vec2 cell;
varying flat vec2 middle;
varying flat vec3 ring;   // how wide it is, how far through its life, how clearly it shows
varying flat vec3 tint;
varying flat float seed;

void vertex() {
	vec3 sizes = MODEL_MATRIX[0].xyz;
	vec3 times = MODEL_MATRIX[1].xyz;
	float age = (now - times.x) / max(times.y, 0.001);
	middle = MODEL_MATRIX[3].xz;
	tint = COLOR.rgb;
	seed = times.z;
	// Fast at first.
	ring = vec3(mix(sizes.y, sizes.x, 1.0 - (1.0 - age) * (1.0 - age)), age, sizes.z);
	cell = middle + VERTEX.xz * (sizes.x + 0.15);
	if (times.y <= 0.0 || age < 0.0 || age >= 1.0) {
		VERTEX = vec3(0.0, 0.0, 1000.0);   // behind the camera
	} else {
		// The surface is level. Closer to the shore the bank hides it.
		vec3 world = vec3(cell.x, ground_height(middle) - water_drop + 0.03 + 0.01 * seed, cell.y);
		VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}

float random(vec2 at) {
	vec3 p = fract(vec3(at.xyx) * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

void fragment() {
	vec2 pixel = floor(cell * PIXELS);
	vec2 fine = (pixel + 0.5) / PIXELS;
	vec2 from = fine - middle;
	float grain = random(pixel + floor(seed * 90.0));
	float turn = atan(from.y, from.x);
	float left = 1.0 - ring.y;
	float away = length(from) + 0.04 * sin(turn * 5.0 + seed * 40.0);
	// A crest that thins out and breaks up, a fainter one inside, and foam where the foot came down.
	float crest = step(abs(away - ring.x), 0.02 + 0.06 * left) * step(grain, left * 1.15);
	float inner = step(abs(away - ring.x * 0.55), 0.045) * step(grain, left * 0.9 - 0.35) * 0.6;
	float foam = step(away, ring.x * 0.8) * step(grain, (left - 0.72) * 1.3);
	float in_water = step(0.12, texture(shore, fine / vec2(textureSize(shore, 0))).r);
	ALBEDO = tint;
	ROUGHNESS = 0.6;
	ALPHA = max(max(crest, inner), foam) * in_water * ring.z * mix(0.12, 0.62, left);
}
