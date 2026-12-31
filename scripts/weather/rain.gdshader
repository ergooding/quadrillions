// Falling rain. The drops fill a box around what the camera looks at and stay where
// they are when it moves: one that leaves the box on one side comes back on the other.
// Each drop only shows where the weather map has rain.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, skip_vertex_transform, fog_disabled;

#include "res://scripts/weather/weather.gdshaderinc"

uniform vec4 color : source_color = vec4(0.72, 0.80, 0.90, 0.42);
uniform vec3 box_center = vec3(0.0);
uniform vec3 box_size = vec3(30.0);
// How far the drops have moved, as a share of the box.
uniform vec3 fallen = vec3(0.0);
// Which way they fall, and how long they look.
uniform vec3 direction = vec3(0.0, -1.0, 0.0);
uniform float streak = 0.6;
uniform float map_size = 192.0;
// Where the fog of war is: 1 is unexplored, 0.52 out of sight. See Weather.hide_rain.
uniform sampler2D fog : filter_nearest, repeat_disable, hint_default_transparent;

varying float strength;

// Four random numbers from 0 to 1 (the "pcg4d" hash).
vec4 random(uint number) {
	uvec4 v = uvec4(number, number + 7919u, number * 31u, 12345u) * 1664525u + 1013904223u;
	v.x += v.y * v.w; v.y += v.z * v.x; v.z += v.x * v.y; v.w += v.y * v.z;
	v ^= v >> 16u;
	v.x += v.y * v.w; v.y += v.z * v.x; v.z += v.x * v.y; v.w += v.y * v.z;
	return vec4(v >> 8u) / 16777216.0;
}

void vertex() {
	vec4 drop = random(uint(INSTANCE_ID));
	vec3 at = box_center + (fract(drop.xyz + fallen - box_center / box_size) - 0.5) * box_size;
	float dark = textureLod(fog, at.xz / map_size, 0.0).a;
	bool on_map = at.xz == clamp(at.xz, vec2(0.0), vec2(map_size));
	// Even light rain is easy to see.
	if (!on_map || dark > 0.93 || drop.w >= sqrt(weather_at(at.xz).g)) {
		POSITION = vec4(0.0, 0.0, -2.0, 1.0);   // out of sight
		strength = 0.0;
	} else {
		vec3 to_camera = CAMERA_POSITION_WORLD - at;
		// At least about a pixel wide, however far away.
		float width = max(0.012, length(to_camera) * 0.0013);
		vec3 side = normalize(cross(direction, to_camera));
		vec3 world = at + side * VERTEX.x * width + direction * VERTEX.y * streak;
		// Drops right in front of the camera would be thick bars.
		strength = smoothstep(2.5, 7.0, length(to_camera)) * (dark > 0.4 ? 0.4 : 1.0);
		VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
		POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
	}
}

void fragment() {
	ALBEDO = color.rgb;
	// Thinner towards both ends.
	ALPHA = color.a * strength * sin(UV.y * PI);
}
