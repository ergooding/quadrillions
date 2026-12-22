// Marks one grid cell: a clear edge and a faint fill, in the instance's color.
// Drawn over buildings, so that a cell behind a wall can still be seen.
shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_disabled, shadows_disabled;

void fragment() {
	vec2 from_edge = min(UV, 1.0 - UV);
	float edge = step(min(from_edge.x, from_edge.y), 0.07);
	ALBEDO = pow(COLOR.rgb, vec3(2.2));   // sRGB to linear
	ALPHA = COLOR.a * mix(0.28, 1.0, edge);
}
