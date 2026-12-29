// Where on the map a pixel of the screen is, for the shaders of FogLook.

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform float map_size = 192.0;

vec3 place_at(vec2 uv, float depth, mat4 to_view, mat4 to_world) {
	vec4 view = to_view * vec4(uv * 2.0 - 1.0, depth, 1.0);
	return (to_world * vec4(view.xyz / view.w, 1.0)).xyz;
}
