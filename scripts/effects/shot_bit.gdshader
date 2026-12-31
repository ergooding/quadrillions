// One bit of a shot: a streak of light, a flash, a cloud of smoke, a chunk of something, a bolt of
// lightning, a flake of snow, an icicle or a cloud that hangs there.
// Shots makes them. The place of an instance isn't a real one: its three columns hold the
// speed, the sizes and gravity, and when it starts, how long it lasts and its kind.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, shadows_disabled, depth_draw_never, skip_vertex_transform;

uniform float now = 0.0;

varying flat vec4 bit;   // kind, how far through its life, a random number
varying flat vec3 tint;
// For a bolt: how long, how thick, how wide the square is, and which of its shapes it has now.
varying flat vec4 arc;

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
		bool stands = (times.z > 3.5 && times.z < 4.5) || (times.z > 5.5 && times.z < 6.5);
		if (stands) {
			// Its velocity is where it goes to.
		} else if (times.z > 4.5 && times.z < 5.5) {
			at += velocity * (1.0 - exp(-4.0 * age)) / 4.0;
			at.y -= sizes.z * age * age;
			// It flutters.
			at.xz += 0.12 * age * sin(vec2(5.0, 4.3) * age + INSTANCE_CUSTOM.r * vec2(40.0, 70.0));
		} else if ((times.z > 1.5 && times.z < 2.5) || times.z > 6.5) {
			// Smoke is slowed down by the air, and rises with less than no gravity.
			at += velocity * (1.0 - exp(-4.0 * age)) / 4.0;
			at.y -= 0.5 * sizes.z * age * age;
		} else {
			at += velocity * age;
			at.y -= 0.5 * sizes.z * age * age;
		}
		vec3 seen = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
		if (stands) {
			bool is_bolt = times.z < 4.5;
			vec3 along = mat3(VIEW_MATRIX) * velocity;
			vec3 side = cross(along, seen);
			side = length(side) > 0.0001 ? normalize(side) : vec3(1.0, 0.0, 0.0);
			float up = 0.5 - UV.y + 0.5;   // 0 where it begins
			if (is_bolt) {
				float thick = max(sizes.x, -seen.z * 0.0016);
				float strays = min(sizes.y, 0.12 + length(velocity) * 0.5);
				arc = vec4(length(velocity), thick, strays, floor(age * 18.0) + INSTANCE_CUSTOM.r * 91.0);
				VERTEX = seen + along * up + side * (UV.x * 2.0 - 1.0) * strays;
			} else {
				// Out at once, and it melts back into the ground.
				float grown = smoothstep(0.0, 0.09, bit.y) * (1.0 - smoothstep(0.7, 1.0, bit.y));
				VERTEX = seen + along * up * sizes.y * grown + side * (UV.x * 2.0 - 1.0) * sizes.x * sqrt(grown);
			}
		} else if (times.z < 0.5) {
			vec3 speed = velocity - vec3(0.0, sizes.z * age, 0.0);
			float flown = min(sizes.y, length(speed) * age);
			vec3 back = -normalize(mat3(VIEW_MATRIX) * speed) * flown;
			vec3 side = cross(back, seen);
			side = length(side) > 0.0001 ? normalize(side) : vec3(1.0, 0.0, 0.0);
			// From far away it would get too thin to see.
			float width = max(sizes.x, -seen.z * 0.0011);
			VERTEX = seen + back * (0.5 - VERTEX.y * 0.5) + side * VERTEX.x * width;
		} else {
			bool is_cloud = times.z > 6.5;
			float size = mix(sizes.x, sizes.y, is_cloud || (times.z > 1.5 && times.z < 2.5) ? 1.0 - pow(1.0 - bit.y, is_cloud ? 6.0 : 3.0) : bit.y);
			float turn = INSTANCE_CUSTOM.r * 6.283;
			if (is_cloud) {
				turn = 0.0;   // lit from above
			} else if (times.z > 4.5) {
				turn += age * (INSTANCE_CUSTOM.r - 0.5) * 5.0;
				size = max(size, -seen.z * 0.0035);
			}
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

// How far a jagged line is to the side at a distance along it.
float jagged(float along, float seed) {
	float coarse = along * 1.7 + seed * 7.3;
	float fine = along * 5.1 + seed * 3.1;
	return (
		mix(hash(vec2(floor(coarse), seed)), hash(vec2(floor(coarse) + 1.0, seed)), fract(coarse)) * 0.68
		+ mix(hash(vec2(floor(fine), seed + 9.0)), hash(vec2(floor(fine) + 1.0, seed + 9.0)), fract(fine)) * 0.32
		- 0.5);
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
	} else if (bit.x > 6.5) {
		// Like the smoke of an explosion, but it stays, and rolls slowly.
		float middle = 1.0 - dot(at, at);
		vec2 spot = at * 1.5 + bit.z * 57.0 + vec2(0.0, bit.y * 1.4);
		float rough = noise(spot * 1.5) * 0.6 + noise(spot * 3.7) * 0.4;
		float solid = middle > 0.0 ? middle * 0.9 + rough * 0.7 - 0.25 : 0.0;
		float opaque = smoothstep(0.0, 0.06, bit.y) * (1.0 - smoothstep(0.45, 1.0, bit.y) * 0.75);
		float shape = step(mix(1.0, 0.42, opaque), solid);
		float rim = step(solid, mix(1.0, 0.42, opaque) + 0.09);
		float light = mix(0.38, 0.85, step(0.30, -at.y * 0.6 + rough * 0.6)) + rim * 0.25;
		shape *= 0.34;
		ALBEDO = tint * light * shape;
		ALPHA = shape;
	} else if (bit.x > 5.5) {
		// Three edges of a crystal, the left one in the light.
		float up = 1.0 - UV.y;
		float wide = min((1.0 - up) * 1.15, 0.75 + up);
		float across = at.x / max(wide, 0.001);
		float shape = step(abs(across), 1.0);
		vec3 ice = across < -0.25 ? mix(tint, vec3(1.0), 0.75) : (across < 0.35 ? tint * 0.8 : tint * vec3(0.28, 0.42, 0.6));
		ice = mix(ice, vec3(1.25), step(0.82, up) + step(abs(across + 0.25), 0.09));
		shape *= 0.92;
		ALBEDO = min(ice, vec3(1.3)) * shape;
		ALPHA = shape;
	} else if (bit.x > 4.5) {
		// Six arms, each with two pairs of twigs.
		float away = length(at);
		float turn = abs(mod(atan(at.y, at.x) + PI / 6.0, PI / 3.0) - PI / 6.0);
		vec2 arm = vec2(cos(turn), sin(turn)) * away;
		float shape = step(arm.y, 0.10) * step(arm.x, 0.95);
		shape = max(shape, step(abs(arm.x - arm.y * 0.6 - 0.42), 0.09) * step(arm.y, 0.32));
		shape = max(shape, step(abs(arm.x - arm.y * 0.6 - 0.70), 0.07) * step(arm.y, 0.20));
		shape *= smoothstep(0.0, 0.25, left);
		ALBEDO = tint * 1.15 * shape;
		ALPHA = shape;
	} else if (bit.x > 3.5) {
		// It finds another way every few pictures, and always begins and ends in the same spots.
		float along = (1.0 - UV.y) * arc.x;
		float ends = min(min(along, arc.x - along) * 1.6, 1.0);
		float line = jagged(along, arc.w) * 0.78 * arc.z * ends;
		float off = at.x * arc.z;
		float far = abs(off - line);
		float thin = 1.0;
		for (int i = 0; i < 3; i++) {
			// Branches that end in the air.
			float seed = arc.w + float(i) * 17.0;
			float start = hash(vec2(seed, 3.0)) * arc.x * 0.85;
			float gone = along - start;
			float reach = 0.5 + hash(vec2(seed, 5.0)) * 0.7;
			if (gone > 0.0 && gone < reach) {
				float way = hash(vec2(seed, 8.0)) > 0.5 ? 1.0 : -1.0;
				float twig = abs(off - line - way * gone * 0.55 - jagged(along * 1.6, seed) * 0.3 * min(gone * 3.0, 1.0));
				float slim = 0.55 * (1.0 - gone / reach);
				if (twig / max(slim, 0.05) < far / thin) {
					far = twig;
					thin = max(slim, 0.05);
				}
			}
		}
		float strong = mix(0.25, 1.0, left) * (hash(vec2(arc.w, 1.0)) > 0.18 ? 1.0 : 0.45);
		float edge = smoothstep(1.0, 0.7, abs(at.x));
		float core = step(far, arc.y * 0.5 * thin);
		float body = step(far, arc.y * 1.25 * thin);
		float glow = exp(-far * 6.5) * 0.45 * edge * ends;
		ALBEDO = (tint * vec3(0.75, 0.7, 1.2) * (glow + body * 1.2) + vec3(2.2) * core) * strong;
		ALPHA = 0.0;
	} else {
		float shape = step(dot(at, at), 0.6 + 0.15 * sin(atan(at.y, at.x) * 3.0 + bit.z * 9.0)) * smoothstep(0.0, 0.2, left);
		ALBEDO = tint * mix(0.6, 1.0, smoothstep(0.8, -0.8, at.x + at.y)) * shape;
		ALPHA = shape;
	}
}
