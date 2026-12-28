// Dims everything that lies under a cloud. It covers the whole window and works out
// from the depth where on the map each pixel is, so nothing else has to know about it.
// It is drawn before other see-through things, so markers and outlines stay bright.
shader_type spatial;
render_mode unshaded, blend_mul, cull_disabled, shadows_disabled, depth_test_disabled, depth_draw_never, fog_disabled;

#include "res://scripts/weather/weather.gdshaderinc"

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
// What is left of the light under a thick cloud, and in heavy rain.
uniform vec3 cloud_light = vec3(0.36, 0.41, 0.50);
uniform vec3 rain_light = vec3(0.74, 0.80, 0.86);

// PIXELS in ground.gdshader.
const float GROUND_PIXELS = 16.0;
// It gets darker in hard steps, like all light.
const float SHADE_STEPS = 3.0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float depth = texture(depth_texture, SCREEN_UV).r;
	if (depth <= 0.0) {
		discard;   // nothing there but the background
	}
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	vec2 at = (INV_VIEW_MATRIX * vec4(view.xyz / view.w, 1.0)).xz;
	// In the pixels of the ground, so that the shade doesn't look smooth on top of them.
	at = (floor(at * GROUND_PIXELS) + 0.5) / GROUND_PIXELS;
	vec4 weather = weather_at(at);
	float shade = floor(cloud_shade(at, weather.r) * SHADE_STEPS + 0.5) / SHADE_STEPS;
	ALBEDO = mix(vec3(1.0), cloud_light, shade)
		* mix(vec3(1.0), rain_light, weather.g);
}
