// A flame that flickers and leans with the wind. It stands still while the game is paused.
// Of the custom data of each, red sets its rhythm apart, and green and blue are where it trails
// to besides, along X and Z.
shader_type spatial;
render_mode unshaded, cull_disabled;

#include "res://scripts/weather/weather.gdshaderinc"

const float HALF_HEIGHT = 0.65;
const float HALF_WIDTH = 0.28;

// How wide it is at the very bottom, as a share of its width.
uniform float foot = 1.0;
uniform vec3 low : source_color = vec3(1.0, 0.896, 0.537);
uniform vec3 high : source_color = vec3(0.936, 0.449, 0.22);

varying float up;

void vertex() {
	vec2 at = MODEL_MATRIX[3].xz;
	vec2 wind = weather_at(at).ba;
	up = clamp(VERTEX.y / (HALF_HEIGHT * 2.0) + 0.5, 0.0, 1.0);
	float rhythm = INSTANCE_CUSTOM.x * TAU;
	float flicker = sin(weather_time * 11.0 + rhythm) * 0.18 + sin(weather_time * 17.0 + rhythm * 2.0) * 0.12;
	VERTEX.y = up * HALF_HEIGHT * 2.0 * (1.0 + flicker);
	VERTEX.xz *= mix(foot, 1.0, smoothstep(0.0, 0.22, up));
	VERTEX.xz *= 1.0 + 0.35 * sin(up * 5.0 - weather_time * 9.0 + rhythm);
	VERTEX.xz += (wind * 0.12 + INSTANCE_CUSTOM.yz * HALF_WIDTH) * up * up;
	VERTEX.xz += vec2(sin(weather_time * 6.0 + rhythm), cos(weather_time * 7.0 + rhythm)) * 0.12 * up * up;
}

void fragment() {
	ALBEDO = mix(low, high, floor(smoothstep(0.1, 0.75, up) * 2.0 + 0.5) / 2.0);
}
