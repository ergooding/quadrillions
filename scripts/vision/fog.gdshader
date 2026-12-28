// The dark over what the player doesn't see. See FogLook.
shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
// One pixel per cell, as dark as its alpha: 1 is unexplored, 0.5 explored and 0 in sight.
uniform sampler2D fog : filter_nearest, repeat_disable, hint_default_transparent;
uniform float map_size = 192.0;
// The ground is drawn in as many hard pixels per cell, so its edge is too.
const float PIXELS = 8.0;
const vec3 NEVER_SEEN = vec3(0.085, 0.10, 0.15);
const vec3 NOT_NOW = vec3(0.42, 0.45, 0.52);

float random(vec2 at) {
	vec3 p = fract(vec3(at.xyx) * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise(vec2 at) {
	vec2 corner = floor(at);
	vec2 part = smoothstep(0.0, 1.0, fract(at));
	return mix(
		mix(random(corner), random(corner + vec2(1.0, 0.0)), part.x),
		mix(random(corner + vec2(0.0, 1.0)), random(corner + vec2(1.0, 1.0)), part.x), part.y
	);
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float depth = textureLod(depth_texture, SCREEN_UV, 0.0).r;
	vec3 device = vec3(SCREEN_UV, depth) * 2.0 - 1.0;
	if (OUTPUT_IS_SRGB) {
		// The Compatibility renderer, whose depth goes from -1 to 1.
	} else {
		device.z = depth;
	}
	vec4 view = INV_PROJECTION_MATRIX * vec4(device, 1.0);
	vec3 world = (INV_VIEW_MATRIX * vec4(view.xyz / view.w, 1.0)).xyz;
	vec2 spot = (floor(world.xz * PIXELS) + 0.5) / PIXELS;
	// A ragged edge, which stays within a cell of the truth.
	vec2 beside = vec2(noise(spot * 1.3), noise(spot * 1.3 + 57.0)) - 0.5;
	beside += (vec2(noise(spot * 3.9 + 11.0), noise(spot * 3.9 + 83.0)) - 0.5) * 0.6;
	float dark = texture(fog, clamp((spot + beside) / map_size, vec2(0.001), vec2(0.999))).a;
	vec3 light = vec3(1.0);
	if (dark > 0.75) {
		light = NEVER_SEEN;
	} else if (dark > 0.25) {
		light = NOT_NOW;
	}
	ALBEDO = light;
}
