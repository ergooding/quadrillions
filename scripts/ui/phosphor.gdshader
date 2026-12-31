// Shows a picture as a tube with one phosphor does: in four shades, with a pattern of dots between
// them. Used by Portrait.
shader_type canvas_item;

uniform vec4 dark : source_color;
uniform vec4 dim : source_color;
uniform vec4 ink : source_color;
uniform vec4 hot : source_color;
// Pixels of the picture for each dot.
uniform float dot_size = 1.0;
// How bright the background of the model is, which stays dark here.
uniform float floor_light = 0.21;
uniform float gain = 1.7;

float bayer(ivec2 at) {
	int x = at.x & 3;
	int y = at.y & 3;
	int swapped = x ^ y;
	return (float(((swapped & 1) << 3) | ((y & 1) << 2) | (swapped & 2) | ((y & 2) >> 1)) + 0.5) / 16.0;
}

void fragment() {
	vec2 cell = floor(UV / TEXTURE_PIXEL_SIZE / dot_size);
	vec4 color = texture(TEXTURE, (cell + 0.5) * dot_size * TEXTURE_PIXEL_SIZE);
	float light = dot(color.rgb, vec3(0.35, 0.45, 0.2));
	light = clamp((light - floor_light) * gain + 0.02, 0.0, 1.0);
	float level = floor(light * 3.0 + bayer(ivec2(cell)));
	COLOR = level < 0.5 ? dark : (level < 1.5 ? dim : (level < 2.5 ? ink : hot));
}
