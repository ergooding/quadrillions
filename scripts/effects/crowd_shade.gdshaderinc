// How dark it is between the units and enemies. CrowdShade draws the map of it.

uniform sampler2D crowd_shade : filter_linear, repeat_disable, hint_default_black;
// How far it reaches along both axes. 0 if there is none.
uniform float crowd_shade_size = 0.0;

// How much of one body keeps away, and the most that a crowd does.
const float CROWD_THICKNESS = 1.3;
const float CROWD_DARKEST = 0.88;

// What to multiply a color with, at a spot this high above the ground.
float crowd_light(vec2 at, float above) {
	if (crowd_shade_size <= 0.0) {
		return 1.0;
	}
	vec2 found = textureLod(crowd_shade, at / crowd_shade_size, 0.0).rg;
	float height = found.g / max(found.r, 0.001);
	float dark = 1.0 - exp(-found.r * CROWD_THICKNESS);
	return 1.0 - CROWD_DARKEST * dark * (1.0 - smoothstep(0.0, max(height, 0.01), above));
}
