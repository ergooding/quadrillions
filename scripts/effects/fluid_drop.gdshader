// A drop of fluid in the air, drawn out along the way it flies. Fluids makes them. The place of an
// instance isn't a real one: its first column holds the velocity, the second the size, a random number
// and the age, and the third whether it runs down a wall. See FluidCore::drops_in.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, shadows_disabled, depth_draw_never, skip_vertex_transform;

varying flat vec3 tint;
varying flat float seed;
// How much longer than wide it is.
varying flat float length_of;

void vertex() {
	vec3 velocity = MODEL_MATRIX[0].xyz;
	vec3 sizes = MODEL_MATRIX[1].xyz;
	tint = COLOR.rgb;
	seed = sizes.y;
	vec3 seen = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	// From far away it would get too thin to see.
	float size = max(sizes.x, -seen.z * 0.0013);
	vec3 along = mat3(VIEW_MATRIX) * velocity;
	float fast = length(along.xy);
	vec2 ahead = fast > 0.01 ? along.xy / fast : vec2(0.0, 1.0);
	length_of = 1.0 + min(fast * 0.055 / size, 3.2);
	if (MODEL_MATRIX[2].x > 0.5) {
		length_of = 3.5;
	}
	// Longer ones are thinner.
	float wide = size / sqrt(length_of) * 1.15;
	VERTEX = seen + vec3(ahead * VERTEX.y * wide * length_of + vec2(ahead.y, -ahead.x) * VERTEX.x * wide, 0.0);
	// UV.y is 0 at the front.
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	// Round in front, and pointed behind.
	float back = (at.y + 1.0) * 0.5;
	float thick = sqrt(max(1.0 - at.y * at.y, 0.0)) * mix(1.0, 0.45, smoothstep(0.25, 1.0, back) * min(length_of - 1.0, 1.0));
	// It wobbles.
	at.x += 0.16 * sin(at.y * 4.0 + seed * 40.0 + TIME * 9.0) * min(length_of - 1.0, 1.0);
	float across = at.x / max(thick, 0.001);
	float shape = step(abs(across), 1.0);
	vec3 color = tint * tint * 0.8 + tint * 0.05;
	// Dark at the rim, and one hard glint.
	color *= mix(1.0, 0.42, step(0.60, abs(across + 0.18)));
	float glint = step(length(vec2((across + 0.32) * 1.0, (at.y + 0.42) * 1.5)), 0.30);
	color = mix(color, vec3(0.9) + tint * 0.3, glint * 0.85);
	ALBEDO = color * shape;
	ALPHA = shape;
}
