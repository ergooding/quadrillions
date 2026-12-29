// The arrow at the front of a building. Drawn over buildings, so that it can still be seen when
// the front is turned away from the camera.
shader_type spatial;
render_mode unshaded, depth_test_disabled, shadows_disabled, skip_vertex_transform;

#include "res://scripts/map/ground_heights.gdshaderinc"

uniform vec4 color : source_color = vec4(1.0);

void vertex() {
	vec4 world = MODEL_MATRIX * vec4(VERTEX, 1.0);
	world.y += ground_height(world.xz);
	VERTEX = (VIEW_MATRIX * world).xyz;
}

void fragment() {
	ALBEDO = color.rgb;
	ALPHA = color.a;
}
