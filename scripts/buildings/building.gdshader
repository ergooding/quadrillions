// The models of buildings and units. What art/kit.py stores in a model:
// COLOR = square root of the color, UV = (light, gloss), UV2 = (tinted, alive).
shader_type spatial;
render_mode cull_disabled;

// The color of the building type, for the parts that take it.
uniform vec3 tint : source_color = vec3(1.0);
// While something is being put up or replaced: only what is below this height, in the space of
// the model, is there. Above it only a lattice shows, or nothing. See BuildingLook.
uniform float built = 10000.0;
// The same from the other side, for what is being replaced.
uniform float gone = -10000.0;
uniform float has_lattice = 1.0;
// From 0 to 1, how hard it is being worked on.
uniform float heat = 0.0;
// Where a part starts above the ground, and how much taller than its model it is.
uniform float lift = 0.0;
uniform float stretch = 1.0;

const vec3 PLAN = vec3(0.25, 0.75, 1.0);
const vec3 WELD = vec3(1.0, 0.55, 0.15);

#include "res://scripts/effects/crowd_shade.gdshaderinc"

varying vec3 at;
// Where it is on the map, and how high above the ground.
varying vec3 place;
varying float alive;
varying vec3 side;

float grain(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 n = vec4(0.0, 1.0, 57.0, 113.0);
	float h = dot(i, vec3(1.0, 57.0, 113.0));
	vec4 a = fract(sin(vec4(h, h + 1.0, h + 57.0, h + 58.0)) * 43758.5453);
	vec4 b = fract(sin(vec4(h + 113.0, h + 114.0, h + 170.0, h + 171.0)) * 43758.5453);
	vec4 c = mix(a, b, f.z);
	vec2 d = mix(c.xz, c.yw, f.x);
	return mix(d.x, d.y, f.y);
}

void vertex() {
	alive = UV2.y;
	side = abs(NORMAL);
	// Flesh breathes.
	VERTEX += NORMAL * alive * (1.0 - UV.x) * 0.018 * sin(TIME * 2.2 + VERTEX.x * 3.0 + VERTEX.y * 2.0);
	at = vec3(VERTEX.x, VERTEX.y * stretch + lift, VERTEX.z);
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	place.y += lift - MODEL_MATRIX[3].y;
}

void fragment() {
	// The edge of the work is a little uneven.
	float line = built + (built < 1000.0 ? (grain(at * 9.0) - 0.5) * 0.10 : 0.0);
	if (place.y < gone) {
		discard;
	}
	vec3 color = COLOR.rgb * COLOR.rgb * mix(vec3(1.0), tint, UV2.x);
	color *= 0.86 + 0.28 * grain(at * 5.0);
	color *= mix(crowd_light(place.xz, place.y), 1.0, UV.x);
	ROUGHNESS = 1.0 - UV.y;
	SPECULAR = 0.35;
	if (place.y > line) {
		// Not there yet: the lattice it will be fitted to.
		vec3 cell = abs(fract(at * 3.0) - 0.5);
		vec3 width = max(vec3(0.03), fwidth(at) * 1.6);
		// A face shows no lines of the direction it looks in, or it would be filled.
		vec3 lines = step(vec3(0.5) - width, cell) * step(side, vec3(0.8));
		if (has_lattice < 0.5 || !FRONT_FACING || max(lines.x, max(lines.y, lines.z)) < 0.5) {
			discard;
		}
		ALBEDO = vec3(0.0);
		EMISSION = PLAN * 0.38;
	} else {
		float edge = built < 1000.0 ? smoothstep(line - 0.14, line, place.y) : 0.0;
		float flicker = 0.6 + 0.4 * sin(TIME * 23.0 + grain(at * 6.0) * 20.0);
		float pulse = mix(1.0, 0.85 + 0.15 * sin(TIME * 2.6), alive);
		if (FRONT_FACING) {
			ALBEDO = color * (1.0 - UV.x);
			EMISSION = color * UV.x * 1.15 * pulse;
		} else {
			// Looking into an unfinished shell.
			NORMAL = -NORMAL;
			ALBEDO = vec3(0.03, 0.032, 0.04);
			EMISSION = WELD * 0.12 * edge;
		}
		EMISSION += WELD * edge * (0.25 + 1.5 * heat * flicker);
	}
}
