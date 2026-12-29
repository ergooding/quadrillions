// The dark over land that the player has explored but doesn't see now, with a soft edge. See FogLook.
shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

#include "res://scripts/vision/fog.gdshaderinc"

// One pixel per cell, as dark as its alpha: 1 is unexplored, 0.86 explored and 0 in sight. See Vision.
uniform sampler2D fog : filter_linear, repeat_disable, hint_default_transparent;

const vec3 NOT_NOW = vec3(0.085, 0.10, 0.15);
const float OUT_OF_SIGHT = 0.86;
// How far the edge is blurred, in cells.
const float SOFT = 1.1;

float darkness_at(vec2 at) {
	float sum = textureLod(fog, at / map_size, 0.0).a;
	sum += textureLod(fog, (at + vec2(SOFT, SOFT)) / map_size, 0.0).a;
	sum += textureLod(fog, (at + vec2(-SOFT, SOFT)) / map_size, 0.0).a;
	sum += textureLod(fog, (at + vec2(SOFT, -SOFT)) / map_size, 0.0).a;
	sum += textureLod(fog, (at + vec2(-SOFT, -SOFT)) / map_size, 0.0).a;
	return sum / 5.0;
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float depth = textureLod(depth_texture, SCREEN_UV, 0.0).r;
	// Nobody has to see the sky.
	if (depth <= 0.0) {
		discard;
	}
	float dark = darkness_at(place_at(SCREEN_UV, depth, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX).xz);
	ALBEDO = mix(vec3(1.0), NOT_NOW, smoothstep(0.0, OUT_OF_SIGHT, dark));
}
