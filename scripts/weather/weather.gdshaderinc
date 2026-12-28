// The weather, for shaders of things it changes. Weather.follow keeps these up to date.

// The maps as they were and as they will be, and how far time is between the two.
// Red is how cloudy it is, green how hard it rains, blue and alpha the wind along X
// and Z in cells per second.
uniform sampler2D weather_before : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D weather_after : filter_linear, repeat_disable, hint_default_black;
uniform float weather_blend = 0.0;
// Where the maps start, on both axes, and how far they reach.
uniform float weather_start = -48.0;
uniform float weather_size = 288.0;

// Fine detail, which the wind has carried this far.
uniform sampler2D weather_noise : filter_linear_mipmap, repeat_enable, hint_default_black;
uniform vec2 weather_drift = vec2(0.0);
// Seconds since the start, which stand still while the game is paused.
uniform float weather_time = 0.0;

vec4 weather_at(vec2 at) {
	vec2 uv = (at - weather_start) / weather_size;
	return mix(textureLod(weather_before, uv, 0.0), textureLod(weather_after, uv, 0.0), weather_blend);
}

// The same as cloud_shade, with softer outlines the higher the smoothness.
float smooth_cloud_shade(vec2 at, float cloudiness, float smoothness) {
	float shape = textureLod(weather_noise, (at - weather_drift) / 150.0, smoothness).r * 0.75
		+ textureLod(weather_noise, (at - weather_drift * 1.1) / 44.0, smoothness * 1.5).r * 0.25;
	float edge = 1.0 - cloudiness;
	return smoothstep(edge - 0.10, edge + 0.22, mix(0.12, 0.88, smoothstep(0.2, 0.8, shape)))
		* mix(0.6, 1.0, cloudiness);
}

// How much of the sunlight clouds take away, from 0 to 1. The map says how cloudy it
// is, and the noise gives the clouds their shape.
float cloud_shade(vec2 at, float cloudiness) {
	return smooth_cloud_shade(at, cloudiness, 0.0);
}

// How hard it blows at a spot right now, around 1. Gusts run ahead of the clouds.
float gust(vec2 at) {
	float noise = textureLod(weather_noise, (at - weather_drift * 2.5) / 60.0, 0.0).r;
	return mix(0.3, 1.7, smoothstep(0.25, 0.75, noise));
}
