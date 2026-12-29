// The mist over what the player has never explored. It hides that land and whatever stands there, and rises
// above it, so that not even its outline shows against the sky. It never covers land that was explored,
// even where it stands in between. See FogLook.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

#include "res://scripts/vision/fog.gdshaderinc"
#include "res://scripts/vision/mist.gdshaderinc"

// Nothing on the map reaches higher than this.
uniform float top = 30.0;
// How much higher the billows on top of the mist go.
uniform float billows = 3.0;

// Looks at the map between the camera and what a pixel shows.
const int STEPS = 64;

bool is_mist(vec3 at) {
	return darkness_at(at.xz) > UNEXPLORED && at.y < top + billows * mist_billows(vec3(at.x, 0.0, at.z));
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
	vec3 high = vec3(map_size, top + billows, map_size);
	vec3 safe = mix(along, vec3(0.00001), lessThan(abs(along), vec3(0.00001)));
	vec3 first = (low - camera) / safe;
	vec3 second = (high - camera) / safe;
	vec3 enters = min(first, second);
	vec3 leaves = max(first, second);
	near = max(max(enters.x, enters.y), max(enters.z, near));
	far = min(min(leaves.x, leaves.y), min(leaves.z, far));

	// Where the line of sight enters the mist.
	float found = -1.0;
	float stride = (far - near) / float(STEPS);
	for (int i = 0; i <= STEPS && stride > 0.0; i++) {
		float reached = near + stride * float(i);
		if (is_mist(camera + along * reached)) {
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
			break;
		}
	}
	if (found < 0.0) {
		if (depth <= 0.0) {
			discard;
		}
		found = distance(end, camera);
	}
	ALBEDO = mist_at(camera + along * found, along);
}
