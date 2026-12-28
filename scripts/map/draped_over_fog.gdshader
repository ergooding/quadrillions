// The same as draped.gdshader, but drawn after the fog, for which it has to be transparent.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, skip_vertex_transform;

#include "res://scripts/map/ground_heights.gdshaderinc"

uniform vec4 color : source_color = vec4(1.0);

void vertex() {
	vec4 world = MODEL_MATRIX * vec4(VERTEX, 1.0);
	world.y += ground_height(world.xz);
	VERTEX = (VIEW_MATRIX * world).xyz;
}

void fragment() {
	ALBEDO = color.rgb * COLOR.rgb;
	ALPHA = color.a;
}
