// The height of the ground, for shaders of things that follow it. Terrain.drape sets
// the texture, which has a pixel for every corner of a cell.
uniform sampler2D ground_heights : filter_nearest, repeat_disable, hint_default_black;

float corner_height(ivec2 at) {
	ivec2 last = textureSize(ground_heights, 0) - 1;
	return texelFetch(ground_heights, clamp(at, ivec2(0), last), 0).r;
}

// The same as Terrain._height_in.
float ground_height(vec2 at) {
	ivec2 corner = ivec2(floor(at));
	vec2 part = fract(at);
	float right = corner_height(corner + ivec2(1, 0));
	float below = corner_height(corner + ivec2(0, 1));
	if (part.x + part.y < 1.0) {
		float first = corner_height(corner);
		return first + (right - first) * part.x + (below - first) * part.y;
	}
	float last = corner_height(corner + ivec2(1, 1));
	return last + (below - last) * (1.0 - part.x) + (right - last) * (1.0 - part.y);
}
