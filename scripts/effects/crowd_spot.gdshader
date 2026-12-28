// The soft spot below one unit or enemy; see CrowdShade.
shader_type canvas_item;
render_mode blend_add, unshaded;

// How high its shade reaches.
uniform float height = 1.0;

void fragment() {
	float away = min(length(UV * 2.0 - 1.0), 1.0);
	float cover = (1.0 - away * away) * (1.0 - away * away);
	// Red is how much there is, and green the same times the height, to get the average.
	COLOR = vec4(cover, cover * height, 0.0, 1.0);
}
