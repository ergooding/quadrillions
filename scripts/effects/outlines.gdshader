// Dark lines around models, and thinner ones along their edges. It covers the whole window and
// finds them from depth and from which way surfaces face, so it costs the same for one unit as
// for thousands. Drawn before other see-through things, so markers and effects stay bright.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_test_disabled, depth_draw_never, fog_disabled;

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D normal_texture : hint_normal_roughness_texture, filter_nearest, repeat_disable;
// Linear, so it looks lighter on screen than the numbers suggest.
uniform vec3 color = vec3(0.012, 0.010, 0.022);
// In pixels of a window 900 high. In larger windows lines grow along. Also in mist.gdshader.
uniform float width = 2.0;
// How strong the lines within a model are.
uniform float creases = 0.75;
// Lines fade between these two distances, or a swarm would be all lines.
uniform float fades_from = 24.0;
uniform float fades_to = 60.0;
uniform float faded = 0.25;

// A little above OUTLINED in cel.gdshaderinc, because the texture is not exact.
const float MODEL = 0.97;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float away(vec2 uv, mat4 to_view) {
	vec4 view = to_view * vec4(uv * 2.0 - 1.0, max(textureLod(depth_texture, uv, 0.0).r, 0.00001), 1.0);
	return -view.z / view.w;
}

void fragment() {
	float here = away(SCREEN_UV, INV_PROJECTION_MATRIX);
	vec4 surface = textureLod(normal_texture, SCREEN_UV, 0.0);
	vec3 facing = normalize(surface.xyz * 2.0 - 1.0);
	vec2 reach = max(floor(width * VIEWPORT_SIZE.y / 900.0 + 0.5), 1.0) / VIEWPORT_SIZE;
	vec2 sides[4] = {vec2(1.0, 0.0), vec2(0.0, 1.0), vec2(-1.0, 0.0), vec2(0.0, -1.0)};
	float line = 0.0;
	for (int i = 0; i < 4; i++) {
		// The outline lies on what is behind the model.
		vec2 beside = SCREEN_UV + sides[i] * reach;
		if (textureLod(normal_texture, beside, 0.0).a < MODEL
				&& here - away(beside, INV_PROJECTION_MATRIX) > 0.10 + 0.006 * here) {
			line = 1.0;
		}
		// Edges within a model get one pixel, on one side.
		if (i < 2 && surface.a < MODEL) {
			vec2 next = SCREEN_UV + sides[i] / VIEWPORT_SIZE;
			vec4 other = textureLod(normal_texture, next, 0.0);
			if (other.a < MODEL && abs(here - away(next, INV_PROJECTION_MATRIX)) < 0.3
					&& dot(facing, normalize(other.xyz * 2.0 - 1.0)) < 0.35) {
				line = max(line, creases);
			}
		}
	}
	ALBEDO = color;
	ALPHA = line * mix(1.0, faded, smoothstep(fades_from, fades_to, here));
}
