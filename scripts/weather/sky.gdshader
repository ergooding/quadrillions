// The sky, with the undersides of the same clouds that shade the ground and bring the rain. It is drawn on
// a sheet behind everything else. Towards the horizon and below it there is mist, so that the
// map doesn't end in nothing. See Weather.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "res://scripts/vision/mist.gdshaderinc"

uniform float bottom = 45.0;
// Linear colors, so they look lighter on screen than the numbers suggest.
uniform vec3 high_color = vec3(0.025, 0.084, 0.214);
uniform vec3 low_color = vec3(0.170, 0.296, 0.393);
// The undersides of clouds, thin and thick, and of those that rain.
uniform vec3 thin_color = vec3(0.390, 0.450, 0.520);
uniform vec3 thick_color = vec3(0.180, 0.225, 0.310);
uniform vec3 rain_color = vec3(0.040, 0.055, 0.089);
// From so far away on, clouds are lost in the haze.
uniform float clear_view = 420.0;

void vertex() {
	// As far away as can be, so that everything else is in front.
	POSITION = vec4(VERTEX.xy, 0.0, 1.0);
}

void fragment() {
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, 0.5, 1.0);
	vec3 along = normalize((INV_VIEW_MATRIX * vec4(view.xyz / view.w, 0.0)).xyz);
	vec3 camera = CAMERA_POSITION_WORLD;
	// The blue in flat bands.
	float up = floor(clamp(along.y / 0.6, 0.0, 1.0) * 6.0 + 0.5) / 6.0;
	vec3 color = mix(low_color, high_color, up);
	float above = bottom - camera.y;
	if (along.y > 0.0 && above > 0.0) {
		float away = above / along.y;
		vec2 at = camera.xz + along.xz * away;
		vec4 weather = weather_at(at);
		float shade = smooth_cloud_shade(at, weather.r, 1.5 + away / 250.0);
		float rain = smoothstep(0.0, 0.25, sqrt(weather.g));
		vec3 cloud = shade > 0.5 ? thick_color : thin_color;
		cloud = mix(cloud, rain_color * (shade > 0.5 ? 1.0 : 1.25), floor(rain * 2.0 + 0.5) / 2.0);
		float haze = floor(clamp(away / clear_view, 0.0, 1.0) * 5.0) / 5.0;
		color = mix(color, cloud, step(0.14, shade) * (1.0 - haze * haze));
	}
	// The mist reaches a little above the horizon, and thins out in billows.
	float reach = (along.y < 0.0 ? 700.0 : 260.0) / max(length(along.xz), 0.001);
	if (along.y < 0.0) {
		reach = min(reach, max(camera.y, 0.0) / -along.y);   // as if it lay where the ground would be
	}
	vec3 beyond = camera + along * reach;
	float billow = mist_billows(vec3(beyond.x, 0.0, beyond.z));
	color = mix(mist_at(beyond, along, reach), color, smoothstep(0.0, 0.07 + 0.13 * billow, along.y));
	ALBEDO = color;
	ROUGHNESS = 1.0;
}
