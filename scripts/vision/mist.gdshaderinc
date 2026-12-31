// The mist that lies over land nobody has explored, and at the horizon. FogLook and the sky share it, so
// that they join without a seam.

#include "res://scripts/weather/weather.gdshaderinc"

// Seen from the side, and from right above. Linear colors, so they look lighter on screen than the
// numbers suggest.
uniform vec3 mist_color = vec3(0.105, 0.140, 0.196);
uniform vec3 mist_from_above = vec3(0.0170, 0.0215, 0.0310);
// The size of the map in cells. Beyond it the mist is this much darker seen from above, over so many cells.
uniform float land_size = 192.0;
const float BEYOND = 0.55;
const float BEYOND_SOFT = 3.0;

// Billows that the wind carries along, from 0 to 1. They must only depend on where the mist is, never on
// the land in it.
float mist_billows(vec3 at) {
	vec2 spot = at.xz + at.y * vec2(1.3, -0.9) - weather_drift * 0.6;
	float large = textureLod(weather_noise, spot / 110.0, 1.5).r;
	float small = textureLod(weather_noise, (spot + at.y * vec2(-0.7, 1.1)) / 37.0, 2.0).r;
	return clamp((large * 0.65 + small * 0.35 - 0.5) * 2.2 + 0.5, 0.0, 1.0);
}

// The color of the mist at a spot, seen along a direction from so far away. It has no hard edges, and is
// all one color in the distance, where billows would only be speckles.
vec3 mist_at(vec3 at, vec3 along, float away) {
	// So are those that one only looks along, which would be stripes.
	float plain = max(smoothstep(60.0, 260.0, away), 1.0 - smoothstep(0.0, 0.10, abs(along.y)));
	float tone = mix(mist_billows(at), 0.5, plain);
	vec2 outside = max(-at.xz, at.xz - land_size);
	float beyond = smoothstep(0.0, BEYOND_SOFT, max(outside.x, outside.y));
	// Not towards the horizon, where the mist has to join the sky.
	beyond *= smoothstep(0.05, 0.35, -along.y);
	return mix(mist_color, mist_from_above, smoothstep(0.0, 0.8, -along.y)) * mix(0.72, 1.28, tone)
		* mix(1.0, BEYOND, beyond);
}
