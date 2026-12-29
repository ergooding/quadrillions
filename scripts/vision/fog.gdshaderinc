// Where the fog of war is, for the shaders of FogLook.

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
// One pixel per cell, as dark as its alpha: 1 is unexplored, 0.86 explored and 0 in sight. See Vision.
uniform sampler2D fog : filter_nearest, repeat_disable, hint_default_transparent;
uniform float map_size = 192.0;
// The ground is drawn in as many hard pixels per cell, so its edge is too.
const float PIXELS = 8.0;
// Darker than this is unexplored, and darker than the other out of sight.
const float UNEXPLORED = 0.93;
const float OUT_OF_SIGHT = 0.4;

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

// Where on the map a pixel of the screen is.
vec3 place_at(vec2 uv, float depth, mat4 to_view, mat4 to_world) {
	vec4 view = to_view * vec4(uv * 2.0 - 1.0, depth, 1.0);
	return (to_world * vec4(view.xyz / view.w, 1.0)).xyz;
}

// How dark the map is at a spot. The edge is ragged, but stays within a cell of the truth.
float darkness_at(vec2 at) {
	vec2 spot = (floor(at * PIXELS) + 0.5) / PIXELS;
	vec2 beside = vec2(noise(spot * 1.3), noise(spot * 1.3 + 57.0)) - 0.5;
	beside += (vec2(noise(spot * 3.9 + 11.0), noise(spot * 3.9 + 83.0)) - 0.5) * 0.6;
	return texture(fog, clamp((spot + beside) / map_size, vec2(0.001), vec2(0.999))).a;
}
