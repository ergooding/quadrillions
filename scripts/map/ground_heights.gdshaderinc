// The height of the ground, for shaders of things that follow it. Terrain.drape sets
// the texture, which has a pixel for every corner of a cell.
uniform sampler2D ground_heights : filter_nearest, repeat_disable, hint_default_black;

float corner_height(ivec2 at) {
	ivec2 last = textureSize(ground_heights, 0) - 1;
	return texelFetch(ground_heights, clamp(at, ivec2(0), last), 0).r;
}

float slope_between(float before, float after) {
	return before * after <= 0.0 ? 0.0 : 2.0 * before * after / (before + after);
}

// A smooth curve from b to c, which never goes above or below both. Returns its
// height and its slope. The same as Terrain._curve.
vec2 curve(vec4 heights, float part) {
	float rise = heights.z - heights.y;
	float first = slope_between(heights.y - heights.x, rise);
	float last = slope_between(rise, heights.w - heights.z);
	float square = 3.0 * rise - 2.0 * first - last;
	float cube = first + last - 2.0 * rise;
	return vec2(
		heights.y + part * (first + part * (square + part * cube)),
		first + part * (2.0 * square + part * 3.0 * cube)
	);
}

// The height of the ground and how much it rises along x and z.
vec3 ground_shape(vec2 at) {
	ivec2 last_cell = textureSize(ground_heights, 0) - 2;
	ivec2 corner = clamp(ivec2(floor(at)), ivec2(0), last_cell);
	vec2 part = clamp(at - vec2(corner), 0.0, 1.0);
	vec4 rows;
	vec4 rises;
	for (int i = 0; i < 4; i++) {
		ivec2 from = corner + ivec2(-1, i - 1);
		vec2 row = curve(vec4(
			corner_height(from), corner_height(from + ivec2(1, 0)),
			corner_height(from + ivec2(2, 0)), corner_height(from + ivec2(3, 0))
		), part.x);
		rows[i] = row.x;
		rises[i] = row.y;
	}
	vec2 along_z = curve(rows, part.y);
	return vec3(along_z.x, mix(rises.y, rises.z, part.y), along_z.y);
}

// The same as Terrain._height_in.
float ground_height(vec2 at) {
	return ground_shape(at).x;
}
