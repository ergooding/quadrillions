// The clods of earth that an Explosion throws up. They fall in an arc and lie where they
// land until they shrink away.
shader_type spatial;
render_mode skip_vertex_transform, shadows_disabled;

#include "res://scripts/map/ground_heights.gdshaderinc"
#include "res://scripts/effects/cel.gdshaderinc"

uniform float age = 0.0;
uniform float radius = 1.0;
uniform float smokes = 1.9;

const float GRAVITY = 20.0;

mat3 turned(float x, float z) {
	return mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(x), sin(x)), vec3(0.0, -sin(x), cos(x)))
		* mat3(vec3(cos(z), sin(z), 0.0), vec3(-sin(z), cos(z), 0.0), vec3(0.0, 0.0, 1.0));
}

void vertex() {
	// COLOR: which way and how fast. INSTANCE_CUSTOM: size, and how it turns.
	float up = COLOR.g * sqrt(radius) * 6.0;
	float falls = 2.0 * up / GRAVITY;
	float time = min(age, falls);
	vec3 at = (MODEL_MATRIX * vec4(COLOR.r, 0.0, COLOR.b, 1.0) - MODEL_MATRIX[3]).xyz;
	at = MODEL_MATRIX[3].xyz + at * radius * 1.7 * time / falls;
	float size = INSTANCE_CUSTOM.r * sqrt(radius) * 0.75 * (1.0 - smoothstep(smokes * 0.7, smokes, age));
	at.y = ground_height(at.xz) + up * time - 0.5 * GRAVITY * time * time + size * 0.25;
	mat3 turn = turned(INSTANCE_CUSTOM.g * 6.0 + time * 9.0, INSTANCE_CUSTOM.b * 6.0 + time * 7.0);
	VERTEX = (VIEW_MATRIX * vec4(at + turn * VERTEX * size, 1.0)).xyz;
	NORMAL = normalize(mat3(VIEW_MATRIX) * (turn * NORMAL));
}

void fragment() {
	ALBEDO = vec3(0.085, 0.06, 0.04);
	ROUGHNESS = OUTLINED;
	// Fresh out of the fire they glow.
	EMISSION = vec3(1.4, 0.45, 0.1) * smoothstep(0.45, 0.0, age);
}
