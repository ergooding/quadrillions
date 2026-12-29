// The color of the sky along a line of sight, from the horizon mist up. The sky itself and the mist share
// it: the mist paints it where land must not show.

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

vec3 sky_at(vec3 camera, vec3 along) {
	// Without bands, because their edges would be lines along the horizon.
	vec3 color = mix(low_color, high_color, clamp(along.y / 0.6, 0.0, 1.0));
	float above = bottom - camera.y;
	if (along.y > 0.0 && above > 0.0) {
		float away = above / along.y;
		vec2 at = camera.xz + along.xz * away;
		vec4 weather = weather_at(at);
		float shade = smooth_cloud_shade(at, weather.r, 1.5 + away / 250.0);
		// The weather map is coarse, and from below its cells would show as diamonds. So the dark of rain
		// has no steps, and follows a spot that is moved about a little.
		vec2 moved = vec2(textureLod(weather_noise, (at - weather_drift) / 90.0, 2.0).r,
			textureLod(weather_noise, (at - weather_drift).yx / 70.0, 2.0).r) - 0.5;
		float rain = smoothstep(0.0, 0.12, weather_at(at + moved * 40.0).g);
		vec3 cloud = shade > 0.5 ? thick_color : thin_color;
		cloud = mix(cloud, rain_color * (shade > 0.5 ? 1.0 : 1.25), rain);
		float haze = clamp(away / clear_view, 0.0, 1.0);
		color = mix(color, cloud, step(0.14, shade) * (1.0 - haze * haze));
	}
	// The mist thins out around the horizon, evenly, because billows would be stripes there.
	float reach = (along.y < 0.0 ? 700.0 : 260.0) / max(length(along.xz), 0.001);
	if (along.y < 0.0) {
		reach = min(reach, max(camera.y, 0.0) / -along.y);   // as if it lay where the ground would be
	}
	vec3 beyond = camera + along * reach;
	color = mix(mist_at(beyond, along, reach), color, smoothstep(-0.07, 0.06, along.y));
	return color;
}
