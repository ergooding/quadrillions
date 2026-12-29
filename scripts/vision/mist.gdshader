// The mist over what the player has never explored. Where that land would show, this paints what one sees
// beyond the map: the mist on the horizon and the sky, as sky_at has them. So unexplored land looks the same
// as no land at all, and nothing gives away its shape or where the map ends. The same creeps over the
// outermost cells of explored land, least where the camera looks, so that it fades into just what is next to
// it. See FogLook.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

#include "res://scripts/vision/fog.gdshaderinc"
#include "res://scripts/weather/sky.gdshaderinc"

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
const float LEAST_COVER = 9.0;
const float MOST_COVER = 18.0;
// The most that the distance veils of explored land.
const float HAZE = 0.45;
// Units and buildings are only covered over so many cells, so that nobody is overlooked.
const float COVER_OF_MODELS = 1.5;
// How much sooner the mist ends at the border of the map.
const float BORDER = 4.0;
// The width in outlines.gdshader.
const float OUTLINE_WIDTH = 2.0;
// Between OUTLINED and SCENERY in cel.gdshaderinc.
const float MODEL = 0.92;

float cells_to_unexplored(vec2 at) {
	vec2 uv = at / map_size;
	return mix(textureLod(edge_before, uv, 0.0).r, textureLod(edge_after, uv, 0.0).r, edge_blend);
}

// The same for land that is seen, which also ends at the border of the map. Mist covers fewer cells there,
// because it never draws back from them.
float cells_to_end(vec2 at) {
	vec2 inside = min(at, map_size - at);
	return min(cells_to_unexplored(at), HIDDEN + max(min(inside.x, inside.y), 0.0) * BORDER);
}

// How thick the mist is so many cells away, from 0 to 1, if it covers explored land up to there.
float mist_over(float cells, float cover) {
	// With a long, thin end.
	return pow(1.0 - smoothstep(HIDDEN, HIDDEN + cover, cells), 1.4);
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

// How much of the land at a spot of the screen is veiled, or -1 if there is only sky.
float veil_at(vec2 uv, float cover, vec3 camera, mat4 to_view, mat4 to_world) {
	float depth = textureLod(depth_texture, uv, 0.0).r;
	if (depth <= 0.0) {
		return -1.0;
	}
	vec3 end = place_at(uv, depth, to_view, to_world);
	if (cells_to_unexplored(end.xz) <= HIDDEN) {
		return 1.0;
	}
	if (textureLod(normal_texture, uv, 0.0).a < MODEL) {
		return mist_over(cells_to_end(end.xz), COVER_OF_MODELS);
	}
	float uneven = cover * mix(0.6, 1.2, mist_billows(vec3(end.x, 0.0, end.z)));
	float away = distance(end, camera);
	return max(mist_over(cells_to_end(end.xz), uneven),
		HAZE * smoothstep(2.0, 6.0, away / (view_distance + 25.0)));
}

void fragment() {
	vec3 camera = CAMERA_POSITION_WORLD;
	// The opening is around the middle of the view, and larger the closer the camera is.
	float aside = smoothstep(0.2, 1.1, length(SCREEN_UV * 2.0 - 1.0));
	float cover = min((LEAST_COVER + view_distance * 0.06) * (1.0 + aside), MOST_COVER);
	float veil = veil_at(SCREEN_UV, cover, camera, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	if (veil < 0.0) {
		// The outline of a model lies on the sky beside it, as wide as in outlines.gdshader, and must not
		// give away what is hidden.
		vec2 reach = max(floor(OUTLINE_WIDTH * VIEWPORT_SIZE.y / 900.0 + 0.5), 1.0) / VIEWPORT_SIZE;
		vec2 sides[4] = {vec2(1.0, 0.0), vec2(0.0, 1.0), vec2(-1.0, 0.0), vec2(0.0, -1.0)};
		for (int i = 0; i < 4; i++) {
			veil = max(veil, veil_at(SCREEN_UV + sides[i] * reach, cover, camera,
				INV_PROJECTION_MATRIX, INV_VIEW_MATRIX));
		}
	}
	if (veil <= 0.002) {
		discard;
	}
	// Not from the depth: with rounding, that would show a trace of the land.
	vec3 along = normalize(place_at(SCREEN_UV, 0.5, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX) - camera);
	ALBEDO = sky_at(camera, along);
	ALPHA = veil;
}
