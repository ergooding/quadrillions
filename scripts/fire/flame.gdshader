// A flame that flickers and leans with the wind. It stands still while the game is paused.
shader_type spatial;
render_mode unshaded, cull_disabled;

#include "res://scripts/weather/weather.gdshaderinc"

const float HALF_HEIGHT = 0.65;

varying float up;

void vertex() {
	vec2 at = MODEL_MATRIX[3].xz;
	vec2 wind = weather_at(at).ba;
	up = clamp(VERTEX.y / (HALF_HEIGHT * 2.0) + 0.5, 0.0, 1.0);
	float rhythm = fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453) * TAU;
	float flicker = sin(weather_time * 11.0 + rhythm) * 0.18 + sin(weather_time * 17.0 + rhythm * 2.0) * 0.12;
	VERTEX.y = up * HALF_HEIGHT * 2.0 * (1.0 + flicker);
	VERTEX.xz *= 1.0 + 0.35 * sin(up * 5.0 - weather_time * 9.0 + rhythm);
	VERTEX.xz += wind * 0.12 * up * up;
	VERTEX.xz += vec2(sin(weather_time * 6.0 + rhythm), cos(weather_time * 7.0 + rhythm)) * 0.12 * up * up;
}

void fragment() {
	vec3 low = vec3(1.0, 0.78, 0.25);
	vec3 high = vec3(0.86, 0.17, 0.04);
	ALBEDO = mix(low, high, floor(smoothstep(0.1, 0.75, up) * 2.0 + 0.5) / 2.0);
}
