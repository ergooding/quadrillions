// The clouds themselves, seen from above. It is drawn on a box that holds the whole layer,
// and follows each pixel's line of sight through it. The clouds stand right above the shade
// and the rain they cause, because all three come from the same maps.
shader_type spatial;
render_mode unshaded, blend_mix, cull_back, shadows_disabled, depth_draw_never, fog_disabled;

#include "res://scripts/weather/weather.gdshaderinc"

const int STEPS = 28;

// The height of the layer's flat bottom, and how thick the thickest clouds are.
uniform float bottom = 45.0;
uniform float thickness = 8.0;
// How far the clouds have faded in, from 0 to 1.
uniform float shown = 0.0;
// The way towards the sun.
uniform vec3 to_sun = vec3(0.0, 1.0, 0.0);
uniform vec3 lit_color : source_color = vec3(0.93, 0.95, 0.97);
uniform vec3 shaded_color : source_color = vec3(0.50, 0.56, 0.65);
// The same where it rains.
uniform vec3 lit_rain_color : source_color = vec3(0.33, 0.38, 0.46);
uniform vec3 shaded_rain_color : source_color = vec3(0.13, 0.16, 0.22);
// How quickly a cloud becomes opaque, for each cell of its depth.
uniform float density = 0.7;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// How high the cloud reaches over a spot, as a share of the thickness, and the rain there.
vec2 cloud_at(vec2 at) {
	vec4 weather = weather_at(at);
	// The maps reach past the ground. Clouds come into being and go before their edge.
	vec2 inside = min(at - weather_start, weather_start + weather_size - at);
	float edge = smoothstep(4.0, 40.0, min(inside.x, inside.y));
	float reach = smooth_cloud_shade(at, weather.r, 2.6) * edge;
	// Steep at the edges and flat on top, with round billows that the wind carries along.
	reach = 1.0 - (1.0 - reach) * (1.0 - reach);
	float large = abs(textureLod(weather_noise, (at - weather_drift * 1.05) / 90.0, 2.5).r - 0.5);
	float small = abs(textureLod(weather_noise, (at - weather_drift * 1.1) / 38.0, 3.5).r - 0.5);
	reach *= 0.55 + 0.30 * smoothstep(0.0, 0.22, large) + 0.15 * smoothstep(0.0, 0.18, small);
	// Even light rain comes from a dark cloud.
	return vec2(reach, smoothstep(0.0, 0.25, sqrt(weather.g)));
}

void fragment() {
	vec3 along = normalize(world - CAMERA_POSITION_WORLD);
	// From where the line of sight enters the box to where it leaves it.
	vec3 low = vec3(weather_start, bottom, weather_start);
	vec3 high = vec3(weather_start + weather_size, bottom + thickness, weather_start + weather_size);
	vec3 safe = mix(along, vec3(0.0001), lessThan(abs(along), vec3(0.0001)));
	vec3 exits = max((low - world) / safe, (high - world) / safe);
	float stride = max(min(exits.x, min(exits.y, exits.z)), 0.0) / float(STEPS);
	// Start each pixel a bit differently, or the steps would show as layers.
	float start = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));

	// How lit and how rainy what shows of the cloud is, as shares of what it covers.
	vec2 seen = vec2(0.0);
	float open = 1.0;
	for (int i = 0; i < STEPS; i++) {
		vec3 at = world + along * stride * (float(i) + start);
		float height = (at.y - bottom) / thickness;
		vec2 cloud = cloud_at(at.xz);
		float inside = smoothstep(0.0, 0.12, cloud.x - height) * smoothstep(0.0, 0.06, height)
			* smoothstep(0.02, 0.15, cloud.x);
		if (inside <= 0.0) {
			continue;
		}
		// In the shade where the cloud is higher on the side of the sun.
		vec3 sunward = at + to_sun * thickness * 0.3;
		float cover = cloud_at(sunward.xz).x - (sunward.y - bottom) / thickness;
		float light = (1.0 - smoothstep(-0.5, 0.4, cover)) * mix(0.55, 1.0, height);
		float passed = exp(-inside * density * stride);
		seen += open * (1.0 - passed) * vec2(light, cloud.y);
		open *= passed;
		if (open < 0.02) {
			break;
		}
	}
	float covered = 1.0 - open;
	seen /= max(covered, 0.001);
	// Three flat tones and a hard edge, like in a comic.
	seen.y = floor(seen.y * 2.0 + 0.5) / 2.0;
	float light = floor(clamp(seen.x * 1.15, 0.0, 1.0) * 2.0 + 0.5) / 2.0;
	vec3 dark = mix(shaded_color, shaded_rain_color, seen.y);
	vec3 bright = mix(lit_color, lit_rain_color, seen.y);
	ALBEDO = mix(dark, bright, light);
	ALPHA = step(0.45, covered) * shown;
}
