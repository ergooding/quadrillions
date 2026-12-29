// The dark over land that the player has explored but doesn't see now. See FogLook.
shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

#include "res://scripts/vision/fog.gdshaderinc"

const vec3 NOT_NOW = vec3(0.085, 0.10, 0.15);

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float depth = textureLod(depth_texture, SCREEN_UV, 0.0).r;
	// Nobody has to see the sky, and the mist covers what is unexplored.
	if (depth <= 0.0) {
		discard;
	}
	float dark = darkness_at(place_at(SCREEN_UV, depth, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX).xz);
	if (dark <= OUT_OF_SIGHT || dark > UNEXPLORED) {
		discard;
	}
	ALBEDO = NOT_NOW;
}
