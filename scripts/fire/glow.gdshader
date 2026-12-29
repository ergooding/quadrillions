// The light around somebody who burns. It always faces the camera.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://scripts/weather/weather.gdshaderinc"

const vec3 FIRE = vec3(1.0, 0.36, 0.07);

varying float brightness;

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
	// Closer to the camera along the line of sight, or the ground would cut it off.
	vec3 seen = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(seen * (1.0 - min(0.9 * size / length(seen), 0.5)), 1.0);
	float rhythm = INSTANCE_CUSTOM.x * TAU;
	brightness = 0.85 + 0.1 * sin(weather_time * 13.0 + rhythm) + 0.05 * sin(weather_time * 23.0 + rhythm * 3.0);
}

void fragment() {
	float near = clamp(1.0 - length(UV * 2.0 - 1.0), 0.0, 1.0);
	ALBEDO = FIRE * near * near * 0.4 * brightness;
}
