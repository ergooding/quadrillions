// The arrows of the route preview. RoutePreview puts each where it is at phase 0, and this moves
// it along to where the next one was. INSTANCE_CUSTOM has the way there, from where it starts: xy
// halfway and zw at the end, and COLOR.a how much of it there is before the stream ends.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, skip_vertex_transform;

#include "res://scripts/map/ground_heights.gdshaderinc"

// How far the arrows are on the way to the next, from 0 to 1.
uniform float phase = 0.0;

void vertex() {
	// The curve through the start, the middle and the end.
	vec2 middle = INSTANCE_CUSTOM.xy;
	vec2 end = INSTANCE_CUSTOM.zw;
	vec2 at = (4.0 * middle - end) * phase + 2.0 * (end - 2.0 * middle) * phase * phase;
	vec2 ahead = 4.0 * middle - end + 4.0 * (end - 2.0 * middle) * phase;
	ahead = length(ahead) > 0.001 ? normalize(ahead) : vec2(0.0, -1.0);
	vec2 point = VERTEX.xz * step(phase, COLOR.a);
	// The arrow points along -Z.
	vec4 world = MODEL_MATRIX * vec4(0.0, VERTEX.y, 0.0, 1.0);
	world.xz += at - ahead * point.y + vec2(-ahead.y, ahead.x) * point.x;
	world.y += ground_height(world.xz);
	VERTEX = (VIEW_MATRIX * world).xyz;
}

void fragment() {
	ALBEDO = COLOR.rgb;
}
