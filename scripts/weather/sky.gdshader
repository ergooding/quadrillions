// The sky, with the undersides of the same clouds that shade the ground and bring the rain. It is drawn on
// a sheet behind everything else. Towards the horizon and below it there is mist, so that the
// map doesn't end in nothing. See Weather.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "res://scripts/weather/sky.gdshaderinc"

void vertex() {
	// As far away as can be, so that everything else is in front.
	POSITION = vec4(VERTEX.xy, 0.0, 1.0);
}

void fragment() {
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, 0.5, 1.0);
	vec3 along = normalize((INV_VIEW_MATRIX * vec4(view.xyz / view.w, 0.0)).xyz);
	vec3 camera = CAMERA_POSITION_WORLD;
	ALBEDO = sky_at(camera, along);
	ROUGHNESS = 1.0;
}
