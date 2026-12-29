// The mist over what the player has never explored. It hides that land and whatever stands there, and rises
// above it, so that not even its outline shows against the sky. It never covers land that was explored,
// even where it stands in between. See FogLook.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

#include "res://scripts/vision/fog.gdshaderinc"
#include "res://scripts/vision/mist.gdshaderinc"

// Nothing on the map reaches higher than this.
uniform float top = 30.0;
// Above that the mist thins out into the sky, over so many cells and in billows.
uniform float fades_over = 14.0;
// A few cells per pixel: how much of them is unexplored, from what explored land has up to 1.
uniform sampler2D soft_fog : filter_linear, repeat_disable, hint_default_white;
uniform float explored = 0.86;

// Looks at the map between the camera and what a pixel shows.
const int STEPS = 64;

// Where nothing may show.
bool is_mist(vec3 at) {
	return at.y < top && darkness_at(at.xz) > UNEXPLORED;
}

// How thick the mist is in front of the sky, from 0 to 1. It thins out upwards, and sideways over
// explored land.
float thickness_at(vec3 at) {
	float unexplored = (textureLod(soft_fog, at.xz / map_size, 0.0).a - explored) / (1.0 - explored);
	float billow = mist_billows(vec3(at.x, 0.0, at.z));
	float height = (at.y - top) / (fades_over * mix(0.45, 1.0, billow));
	return smoothstep(0.0, 0.5, unexplored) * (1.0 - smoothstep(0.0, 1.0, height));
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float depth = textureLod(depth_texture, SCREEN_UV, 0.0).r;
	vec3 camera = CAMERA_POSITION_WORLD;
	vec3 end = place_at(SCREEN_UV, max(depth, 0.000001), INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	vec3 along = normalize(end - camera);
	if (depth > 0.0 && darkness_at(end.xz) <= UNEXPLORED) {
		discard;
	}
	// The part of the line of sight that is over the map and below the top of the mist.
	float far = depth > 0.0 ? distance(end, camera) : 100000.0;
	float near = 0.0;
	vec3 low = vec3(0.0, -100.0, 0.0);
	vec3 high = vec3(map_size, depth > 0.0 ? top : top + fades_over, map_size);
	vec3 safe = mix(along, vec3(0.00001), lessThan(abs(along), vec3(0.00001)));
	vec3 first = (low - camera) / safe;
	vec3 second = (high - camera) / safe;
	vec3 enters = min(first, second);
	vec3 leaves = max(first, second);
	near = max(max(enters.x, enters.y), max(enters.z, near));
	far = min(min(leaves.x, leaves.y), min(leaves.z, far));

	// Where the line of sight enters the mist. If it only passes through where that is thin, where it is
	// thickest there.
	float found = depth > 0.0 ? far : -1.0;
	float thickness = depth > 0.0 ? 1.0 : 0.0;
	float stride = (far - near) / float(STEPS);
	for (int i = 0; i <= STEPS && stride > 0.0; i++) {
		float reached = near + stride * float(i);
		vec3 at = camera + along * reached;
		if (is_mist(at)) {
			// Go back to where it began, or the steps would show.
			float before = max(reached - stride, near);
			for (int j = 0; j < 5; j++) {
				float middle = (before + reached) * 0.5;
				if (is_mist(camera + along * middle)) {
					reached = middle;
				} else {
					before = middle;
				}
			}
			found = reached;
			thickness = 1.0;
			break;
		}
		if (depth <= 0.0) {
			float here = thickness_at(at);
			if (here > thickness) {
				thickness = here;
				found = reached;
			}
		}
	}
	if (thickness <= 0.0) {
		discard;
	}
	if (depth <= 0.0 && !is_mist(camera + along * found)) {
		// Closer to where exactly it is thickest, or the steps would show here too.
		float from = max(found - stride, near);
		float to = min(found + stride, far);
		for (int j = 0; j < 7; j++) {
			float one = mix(from, to, 0.35);
			float other = mix(from, to, 0.65);
			if (thickness_at(camera + along * one) > thickness_at(camera + along * other)) {
				to = other;
			} else {
				from = one;
			}
		}
		found = (from + to) * 0.5;
		thickness = max(thickness, thickness_at(camera + along * found));
	}
	ALBEDO = mist_at(camera + along * found, along);
	ALPHA = thickness;
}
