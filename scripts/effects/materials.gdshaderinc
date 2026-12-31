// Metal, wood, cloth and clay, which everything made or alive is of. Each takes the light in a way
// of its own, in the hard steps of the comic look. art/materials.py paints their tiles, in this
// order: steel, enamel, rivets | boards, carved | canvas, wool | clay, wet, bricks, stones, shingles |
// muscle, folds, warts, scales, stripes, spots, patches, veins, which are clay too: raw muscle and hides.
// A model has the number of its tile plus MADE_FROM in the alpha of its color. Whatever includes
// this includes it before cel.gdshaderinc, and sets the varyings in fragment().

const float MADE_FROM = 100.0;
const float STEEL = 0.0;
const float ENAMEL = 1.0;
const float LAST_METAL = 2.5;
const float LAST_WOOD = 4.5;
const float LAST_CLOTH = 6.5;
const float WET = 8.0;
const float LAST_STONE = 11.5;
// Raw muscle, which is as wet. What comes after it are hides.
const float MUSCLE = 12.0;
// Below this a surface is plain, of nature or a light, and is lit like everything else.
const float PLAIN = -0.5;

// How deep the relief of the tiles looks, and how much metal mirrors.
const float RELIEF = 1.25;
const float MIRROR = 0.85;
// How strongly metal mirrors where it is only brushed, and how polished its worn edges are.
const float BRUSHED = 0.72;
const float EDGES = 0.75;
// How much brighter polished spots are than what they mirror, so that they show on every side.
const float POLISHED = 0.30;
// How often a second clay looks touched again, and how far it moves then.
const float TOUCHES = 8.0;
const float TOUCH = 0.0045;
// How much of the light still falls on clay in hard steps. The rest runs softly over it.
const float CLAY_STEPS = 0.45;
// How lumpy it is, and how much of the relief of its tile shows.
const float LUMPS = 0.024;
const float DENTS = 1.7;
// What a hide turns to where its tile is dark, and how much brighter it is where that is pale.
const vec3 MARKED = vec3(0.17, 0.10, 0.20);
const float PALER = 0.70;

uniform sampler2DArray made : filter_linear_mipmap_anisotropic, repeat_enable;

// The number of its tile, or below PLAIN, and which way it is brushed or grown.
varying float made_of;
varying vec3 fibre;
// The color of its glints.
varying vec3 glint_color;

// True for what is alive: clay, but not of stone.
bool is_flesh(float kind) {
	return kind > LAST_CLOTH && (kind < WET + 0.5 || kind > LAST_STONE);
}

bool is_wet(float kind) {
	return abs(kind - WET) < 0.5 || abs(kind - MUSCLE) < 0.5;
}

// What metal mirrors: a deep sky that is white at the horizon, a hard dark line of woods, lit ground, and a lamp.
vec3 around(vec3 r) {
	r = normalize(r);
	float lamp = dot(r, normalize(vec3(-0.35, 0.72, 0.55)));
	// Bands with clean edges, by height, so that the colors stay true.
	float up = r.y * 5.0;
	float soft = max(fwidth(up), 0.02);
	float h = (floor(up) + smoothstep(0.5 - soft, 0.5 + soft, fract(up))) / 5.0;
	vec3 low = mix(vec3(0.05, 0.045, 0.06), vec3(0.30, 0.24, 0.16), smoothstep(-0.15, -0.7, h));
	vec3 sky = mix(vec3(1.30, 1.22, 1.06), vec3(0.30, 0.40, 0.56), smoothstep(0.08, 0.42, h)) * mix(1.0, 0.72, smoothstep(0.5, 1.0, h));
	float edge = max(fwidth(lamp), 0.004);
	vec3 c = mix(low, sky, smoothstep(-0.01, 0.02, r.y));
	return c + vec3(1.5, 1.45, 1.3) * smoothstep(0.93 - edge, 0.93 + edge, lamp);
}

// The same for brushed metal, whose fine strokes smear what it mirrors: only a soft light band is left.
vec3 around_brushed(vec3 r) {
	r = normalize(r);
	vec3 low = mix(vec3(0.16, 0.15, 0.16), vec3(0.24, 0.20, 0.16), smoothstep(0.0, -0.8, r.y));
	vec3 sky = mix(vec3(0.92, 0.88, 0.80), vec3(0.36, 0.42, 0.52), smoothstep(0.10, 0.75, r.y));
	return mix(low, sky, smoothstep(-0.30, 0.22, r.y));
}

// In three steps with clean edges.
float in_steps(float v) {
	float s = v * 3.0;
	return clamp((floor(s) + smoothstep(0.42, 0.58, fract(s))) / 3.0, 0.0, 1.0);
}

// How much light falls on it, and what it glints with.
void made_light(float kind, vec3 along_it, vec3 glint, vec3 normal, vec3 to_light, vec3 view, out vec3 lit, out vec3 gleam) {
	float ndl = dot(normal, to_light);
	vec3 h = normalize(to_light + view);
	float nh = max(dot(normal, h), 0.0);
	float nv = max(dot(normal, view), 0.0);
	lit = vec3(max(ndl, 0.0));
	gleam = vec3(0.0);
	if (kind < LAST_METAL) {
		float along = dot(along_it, h);
		float streak = pow(max(1.0 - along * along, 0.0), 40.0) * pow(nh, 6.0);
		float sharp = pow(nh, 44.0) * 1.8;
		if (kind < STEEL + 0.5) { sharp = mix(pow(nh, 90.0), streak, 0.55) * 2.6; } else if (kind < ENAMEL + 0.5) { sharp = pow(nh, 110.0) * 1.7; }
		gleam = glint * sharp;
	} else if (kind < LAST_WOOD) {
		lit = vec3(max((ndl + 0.15) / 1.15, 0.0));
		float along = dot(along_it, h);
		// Oil lies on it: a long glint along the grain, and a small hard one.
		gleam = vec3(0.95, 0.78, 0.56) * (0.55 * pow(max(1.0 - along * along, 0.0), 22.0) * pow(nh, 10.0) + 0.5 * pow(nh, 60.0));
	} else if (kind < LAST_CLOTH) {
		lit = vec3(max((ndl + 0.45) / 1.45, 0.0)) * 0.95;
		gleam = vec3(0.16) * pow(1.0 - nv, 2.5) * max(ndl + 0.3, 0.0);
	} else {
		// Light goes a little way into clay, and red comes back out furthest.
		vec3 wrap = vec3(0.36, 0.32, 0.29);
		lit = max((vec3(ndl) + wrap) / (1.0 + wrap), vec3(0.0));
		// Warm hands have made it smooth and a little greasy.
		gleam = vec3(0.20 * pow(nh, 6.0) + 0.16 * pow(nh, 26.0));
		if (is_wet(kind)) { gleam = vec3(0.75 * pow(nh, 60.0) + 0.25 * pow(nh, 9.0)); }
		if (is_flesh(kind)) {
			vec3 hard = vec3(in_steps(lit.r), in_steps(lit.g), in_steps(lit.b));
			lit = mix(lit, hard, CLAY_STEPS);
			gleam *= smoothstep(0.0, 0.2, ndl);
			return;
		}
	}
	lit = vec3(in_steps(lit.r), in_steps(lit.g), in_steps(lit.b));
	gleam = floor(gleam * 4.0 + 0.5) / 4.0;
	gleam *= step(0.0, ndl);
}
