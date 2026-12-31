// What is wet from a fight. Fluids makes both pictures: what lies on the ground, with several spots per
// cell, and what stuck to the building on a cell. Alpha is the square root of how thick it is, and
// the color is multiplied with that.

uniform sampler2D fluid_map : filter_linear, repeat_disable, hint_default_transparent;
uniform sampler2D fluid_walls : filter_nearest, repeat_disable, hint_default_transparent;
// How far it reaches along both axes. 0 if there is none.
uniform float fluid_size = 0.0;
uniform float fluid_deepest = 0.25;

vec4 fluid_in(vec4 found) {
	return vec4(found.rgb / max(found.a, 0.004), found.a * found.a * fluid_deepest);
}

// The color of what lies at a spot, and how thick it is.
vec4 fluid_at(vec2 at) {
	if (fluid_size <= 0.0) {
		return vec4(0.0);
	}
	return fluid_in(textureLod(fluid_map, at / fluid_size, 0.0));
}

// The same for what runs down the building on a cell.
vec4 fluid_on_wall(vec2 at) {
	if (fluid_size <= 0.0) {
		return vec4(0.0);
	}
	return fluid_in(textureLod(fluid_walls, at / fluid_size, 0.0));
}

// How it looks from above: bright where it is thin and nearly black where it is deep. thick goes from
// 0 to 1.
vec3 fluid_color(vec3 tone, float thick) {
	return tone * tone * mix(0.62, 0.20, clamp(thick, 0.0, 1.0)) + tone * 0.015;
}
