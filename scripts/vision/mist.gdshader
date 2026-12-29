// The mist over what the player has never explored. It hides that land and whatever stands there, and rises
// above it, so that not even its outline shows against the sky. It creeps over the outermost cells of
// explored land, least where the camera looks, so that it has no edge. See FogLook.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

#include "res://scripts/vision/fog.gdshaderinc"
#include "res://scripts/vision/mist.gdshaderinc"

// Nothing on the map reaches higher than this.
uniform float top = 30.0;
// Above that the mist thins out into the sky, over so many cells and in billows.
uniform float fades_over = 14.0;
// How many cells it is to the nearest unexplored one, for every cell. MistEdge makes the next one while the
// mist draws back from the last.
uniform sampler2D edge_before : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D edge_after : filter_linear, repeat_disable, hint_default_black;
uniform float edge_blend = 1.0;
// How far the camera is from the spot it looks at.
uniform float view_distance = 22.0;
uniform sampler2D normal_texture : hint_normal_roughness_texture, filter_nearest, repeat_disable;

// Up to so many cells from an unexplored one, nothing may show. Between the middles of cells the distance
// is blended, and nowhere in an unexplored cell is it more than this.
const float HIDDEN = 1.0;
// Mist covers this many cells beyond that in the middle of the view and seen from close by, and at most.
const float LEAST_COVER = 3.0;
const float MOST_COVER = 8.0;
// The most that the distance veils of explored land.
const float HAZE = 0.45;
// Units and buildings are only covered over so many cells, so that nobody is overlooked.
const float COVER_OF_MODELS = 1.5;
// How much sooner the mist ends at the border of the map.
const float BORDER = 2.0;
// Between OUTLINED and SCENERY in cel.gdshaderinc.
const float MODEL = 0.92;

// Looks at the map between the camera and what a pixel shows.
const int STEPS = 64;

float cells_to_unexplored(vec2 at) {
	vec2 uv = at / map_size;
	return mix(textureLod(edge_before, uv, 0.0).r, textureLod(edge_after, uv, 0.0).r, edge_blend);
}

// Where nothing may show.
bool is_mist(vec3 at) {
	return at.y < top && cells_to_unexplored(at.xz) <= HIDDEN;
}

// The same for land that is seen, which also ends at the border of the map. Mist covers fewer cells there,
// because it never draws back from them.
float cells_to_end(vec2 at) {
	vec2 inside = min(at, map_size - at);
	return min(cells_to_unexplored(at), HIDDEN + max(min(inside.x, inside.y), 0.0) * BORDER);
}

// How thick the mist is so many cells away, from 0 to 1, if it covers explored land up to there.
float mist_over(float cells, float cover) {
	return 1.0 - smoothstep(HIDDEN, HIDDEN + cover, cells);
}

// The same in front of the sky, where it also thins out upwards. At the border of the map there is none, or
// it would hide the sky.
float thickness_at(vec3 at, float cover) {
	float billow = mist_billows(vec3(at.x, 0.0, at.z));
	float height = (at.y - top) / (fades_over * mix(0.45, 1.0, billow));
	return mist_over(cells_to_unexplored(at.xz), cover) * (1.0 - smoothstep(0.0, 1.0, height));
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float depth = textureLod(depth_texture, SCREEN_UV, 0.0).r;
	vec3 camera = CAMERA_POSITION_WORLD;
	vec3 end = place_at(SCREEN_UV, max(depth, 0.000001), INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	vec3 along = normalize(end - camera);
	// The opening is around the middle of the view, and larger the closer the camera is.
	float aside = smoothstep(0.2, 1.1, length(SCREEN_UV * 2.0 - 1.0));
	float cover = (LEAST_COVER + view_distance * 0.03) * (1.0 + aside);
	if (depth > 0.0 && !is_mist(end)) {
		float veil;
		if (textureLod(normal_texture, SCREEN_UV, 0.0).a < MODEL) {
			veil = mist_over(cells_to_end(end.xz), COVER_OF_MODELS);
		} else {
			cover *= mix(0.6, 1.4, mist_billows(vec3(end.x, 0.0, end.z)));
			veil = mist_over(cells_to_end(end.xz), min(cover, MOST_COVER));
			float away = distance(end, camera);
			veil = max(veil, HAZE * smoothstep(2.0, 6.0, away / (view_distance + 25.0)));
		}
		if (veil <= 0.0) {
			discard;
		}
		ALBEDO = mist_at(end, along, distance(end, camera));
		ALPHA = veil;
	} else {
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
				float here = thickness_at(at, cover);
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
				if (thickness_at(camera + along * one, cover) > thickness_at(camera + along * other, cover)) {
					to = other;
				} else {
					from = one;
				}
			}
			found = (from + to) * 0.5;
			thickness = max(thickness, thickness_at(camera + along * found, cover));
		}
		ALBEDO = mist_at(camera + along * found, along, found);
		ALPHA = thickness;
	}
}
