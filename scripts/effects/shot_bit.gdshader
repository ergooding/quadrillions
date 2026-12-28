// One bit of a shot: a streak of light, a flash, a cloud of smoke or a chunk of something.
// Shots makes them. The place of an instance isn't a real one: its three columns hold the
// speed, the sizes and gravity, and when it starts, how long it lasts and its kind.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, shadows_disabled, depth_draw_never, skip_vertex_transform;

uniform float now = 0.0;

varying flat vec4 bit;   // kind, how far through its life, a random number
varying flat vec3 tint;

void vertex() {
	vec3 velocity = MODEL_MATRIX[0].xyz;
	vec3 sizes = MODEL_MATRIX[1].xyz;
	vec3 times = MODEL_MATRIX[2].xyz;
	float age = now - times.x;
	bit = vec4(times.z, clamp(age / max(times.y, 0.001), 0.0, 1.0), INSTANCE_CUSTOM.r, 0.0);
	tint = COLOR.rgb;
	if (age < 0.0 || age >= times.y || times.y <= 0.0) {
		VERTEX = vec3(0.0, 0.0, 1000.0);   // behind the camera
	} else {
		vec3 at = MODEL_MATRIX[3].xyz;
		if (times.z > 1.5 && times.z < 2.5) {
			// Smoke is slowed down by the air, and rises with less than no gravity.
			at += velocity * (1.0 - exp(-4.0 * age)) / 4.0;
			at.y -= 0.5 * sizes.z * age * age;
		} else {
			at += velocity * age;
			at.y -= 0.5 * sizes.z * age * age;
		}
		vec3 seen = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
		if (times.z < 0.5) {
			vec3 speed = velocity - vec3(0.0, sizes.z * age, 0.0);
			float flown = min(sizes.y, length(speed) * age);
			vec3 back = -normalize(mat3(VIEW_MATRIX) * speed) * flown;
			vec3 side = cross(back, seen);
			side = length(side) > 0.0001 ? normalize(side) : vec3(1.0, 0.0, 0.0);
			// From far away it would get too thin to see.
			float width = max(sizes.x, -seen.z * 0.0011);
			VERTEX = seen + back * (0.5 - VERTEX.y * 0.5) + side * VERTEX.x * width;
		} else {
			float size = mix(sizes.x, sizes.y, times.z > 1.5 && times.z < 2.5 ? 1.0 - pow(1.0 - bit.y, 3.0) : bit.y);
			float turn = INSTANCE_CUSTOM.r * 6.283;
			vec2 corner = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * VERTEX.xy;
			VERTEX = seen + vec3(corner * size, 0.0);
		}
	}
}

float hash(vec2 at) {
	return fract(sin(dot(at, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = fract(at);
	part = part * part * (3.0 - 2.0 * part);
	return mix(
		mix(hash(cell), hash(cell + vec2(1.0, 0.0)), part.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), part.x), part.y);
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float left = 1.0 - bit.y;
	if (bit.x < 0.5) {
		// Hot in the middle and at the front, which is the top of the square.
		// Pointed at both ends.
		float thick = max(smoothstep(-1.0, -0.35, at.y) * mix(1.0, 0.35, smoothstep(-0.35, 1.0, at.y)), 0.001);
		float across = max(1.0 - at.x * at.x / (thick * thick), 0.0);
		float along = smoothstep(1.0, -0.6, at.y);
		float light = across * across * along;
		ALBEDO = (tint * 2.2 * light + vec3(2.0, 1.8, 1.4) * pow(across, 6.0) * along * along) * mix(0.5, 1.0, left);
		ALPHA = 0.0;
	} else if (bit.x < 1.5) {
		// A round glow with uneven rays.
		float away = length(at);
		float turn = atan(at.y, at.x);
		float rays = 0.55 + 0.25 * sin(turn * 5.0 + bit.z * 40.0) + 0.2 * sin(turn * 9.0 + bit.z * 90.0);
		float glow = max(1.0 - away, 0.0);
		// A hard star with a hot middle, in a faint glow.
		float star = step(away, rays * mix(0.35, 0.9, left));
		float core = step(away, rays * 0.45 * left);
		ALBEDO = tint * (glow * glow * 0.7 + star * 1.3) * mix(0.5, 1.0, left) + vec3(2.4, 2.1, 1.6) * core;
		ALPHA = 0.0;
	} else if (bit.x < 2.5) {
		float middle = 1.0 - dot(at, at);
		float rough = noise(at * 2.2 + bit.z * 57.0) * 0.6 + noise(at * 5.0 + bit.z * 31.0) * 0.4;
		float shape = step(mix(1.3, 0.45, left), middle * 0.9 + rough * 0.6 - 0.2) * 0.35;
		ALBEDO = tint * mix(0.75, 1.1, step(0.5, rough)) * shape;
		ALPHA = shape;
	} else {
		float shape = step(dot(at, at), 0.6 + 0.15 * sin(atan(at.y, at.x) * 3.0 + bit.z * 9.0)) * smoothstep(0.0, 0.2, left);
		ALBEDO = tint * mix(0.6, 1.0, smoothstep(0.8, -0.8, at.x + at.y)) * shape;
		ALPHA = shape;
	}
}
