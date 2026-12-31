// A picture that was recorded on tape, sent by antenna and shown on a tube, in that order.
// One pass over the window, so it costs the same whatever is in view. See DroneFeed.
shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D last_frame : repeat_disable, filter_linear, hint_default_black;
// How much of everything there is. At 0 the picture is as it was.
uniform float strength : hint_range(0.0, 1.0) = 0.2;
// How bad the reception is: snow, tearing lines and echoes.
uniform float interference : hint_range(0.0, 1.0) = 0.15;
// How far bright things shine.
uniform float glow : hint_range(0.0, 1.0) = 0.35;
// How much detail the tape lost.
uniform float softness : hint_range(0.0, 1.0) = 0.15;
// The rim of the tube and the reflection on it.
uniform float glass : hint_range(0.0, 1.0) = 0.7;
// How far the glass bends the picture. 0 while it lies over the interface, or buttons wouldn't
// be where they seem to be.
uniform float bending : hint_range(0.0, 1.0) = 0.0;
// How badly an explosion upsets the reception right now, and at which height of the picture.
uniform float jam : hint_range(0.0, 1.0) = 0.0;
uniform float jam_at = 0.5;
// The share of the frame before that the tube still shows.
uniform float kept : hint_range(0.0, 1.0) = 0.0;

// Lines of the picture, at most. Every line is a whole number of pixels, or they would
// form patterns.
const float LINES = 300.0;
// Television pictures change this often.
const float FRAMES = 24.0;
// These three are the same in TubeGlass, which corrects the cursor for the bent picture.
const float FLAT = 0.5;
const float PULL = 0.11;
const float BOW = 0.045;

float random(vec2 at) {
	vec3 p = fract(at.xyx * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

// Goes smoothly from one random number to the next.
float wander(float at) {
	float from = floor(at);
	return mix(random(vec2(from, 7.0)), random(vec2(from + 1.0, 7.0)), smoothstep(0.0, 1.0, at - from));
}

// Brightness and two colors, which is how television sends a picture.
vec3 to_signal(vec3 c) {
	return vec3(dot(c, vec3(0.299, 0.587, 0.114)),
		dot(c, vec3(0.596, -0.274, -0.322)), dot(c, vec3(0.211, -0.523, 0.312)));
}

vec3 to_color(vec3 s) {
	return vec3(dot(s, vec3(1.0, 0.956, 0.621)),
		dot(s, vec3(1.0, -0.272, -0.647)), dot(s, vec3(1.0, -1.106, 1.703)));
}

// Glow, afterimage, softness and glass have settings of their own, so they are there in full
// at a low strength already. They only fade out right before 0.
float present() {
	return smoothstep(0.0, 0.12, strength);
}

vec3 receive(vec2 uv, float blur) {
	return to_signal(textureLod(screen, uv, blur).rgb);
}

// How close to the rim, from 0 in the flat middle to 1.
float nearness(vec2 off) {
	vec2 square = off * off;
	vec2 eighth = square * square * square * square;
	return clamp((pow(eighth.x + eighth.y, 0.125) - FLAT) / (1.0 - FLAT), 0.0, 1.0);
}

// Which place of the picture shows here. Thick glass stretches it on the way to the rim, and
// squeezes it together right in front of it. The same as _bend in TubeGlass.
vec2 bend(vec2 off, float near) {
	float pull = 6.75 * near * near * (1.0 - near) * PULL * bending;
	return off * (1.0 - pull + BOW * bending * near * near * off.yx * off.yx);
}

void fragment() {
	vec2 window = 1.0 / SCREEN_PIXEL_SIZE;
	float pitch = max(ceil(window.y / LINES), 2.0);
	float line = floor(FRAGCOORD.y / pitch);
	float frame = mod(floor(TIME * FRAMES), 997.0);
	// Sizes are in shares of the height, so a wide window looks the same.
	float unit = window.y / window.x;
	vec2 off = SCREEN_UV * 2.0 - 1.0;
	float near = nearness(off);
	// What the glass does to colors and focus grows towards the rim.
	float thick = near * near * glass * present();
	vec2 bent = bend(off, near) * 0.5 + 0.5;
	vec2 uv = bent;
	// An explosion upsets the lines around it, and a strong one all of them.
	float hit = jam * exp(-pow((uv.y - jam_at) / mix(0.10, 0.90, jam), 2.0));
	float blur = softness * present() * 1.4 + thick * 0.7 + hit * 1.2;

	// The tape: lines shiver a little, and now and then a band of them tears while it wanders up.
	float shiver = (random(vec2(line, frame)) - 0.5) * 0.0022;
	float spell = smoothstep(0.50, 0.72, wander(TIME * 0.35)) * interference;
	float band_at = 1.15 - fract(TIME * 0.11) * 1.3;
	float band = exp(-pow((uv.y - band_at) / 0.035, 2.0)) * spell;
	float tear = band * (random(vec2(line, frame + 31.0)) * 0.5 + 0.5) * 0.075;
	uv.x += (shiver * (0.4 + interference) + tear) * unit * strength;
	// Strips of lines jump aside, every line shakes, the top leans over and the picture bounces.
	float beat = mod(floor(TIME * 14.0), 997.0);
	float strip = floor(line / 9.0 + random(vec2(beat, 3.0)));
	float jump = (random(vec2(strip, beat)) - 0.5) * step(0.45, random(vec2(strip, beat + 41.0)));
	uv.x += hit * (jump * 0.36 + (random(vec2(line, frame + 11.0)) - 0.5) * 0.030) * unit;
	uv.x += jam * jam * 0.16 * exp(-uv.y * 5.0) * sin(TIME * 11.0) * unit;
	uv.y += jam * jam * 0.030 * sin(TIME * 17.0);

	// Brightness is a little soft, and color far softer and late.
	float reach = (0.0018 * strength + 0.0022 * softness * present()) * unit;
	vec3 got = receive(uv, blur);
	float light = got.x * 0.5
		+ (receive(uv + vec2(reach, 0.0), blur).x + receive(uv - vec2(reach, 0.0), blur).x) * 0.25;
	// Edges ring, as if somebody had turned up the sharpness.
	light += (got.x - receive(uv - vec2(reach * 3.0, 0.0), blur).x) * 0.30 * strength;
	vec2 tint = vec2(0.0);
	for (int i = 0; i < 5; i++) {
		tint += receive(uv + vec2(((float(i) - 3.3) * 0.0052 * strength - hit * 0.030) * unit, 0.0), blur).yz * 0.2;
	}
	// The antenna also gets the picture by way of a hill, a moment later.
	float echo = receive(uv - vec2(0.030 * unit, 0.0), blur).x - got.x;
	light += echo * (0.30 * strength * interference + 0.45 * hit);

	// Snow, and bright scratches where the tape lost its coating.
	float grain = random(vec2(floor(FRAGCOORD.x / (pitch * 1.5)), line) + frame * vec2(17.0, 59.0)) - 0.5;
	light += grain * ((0.05 + 0.13 * interference + band * 0.7) * strength + 0.42 * hit);
	float scratch = step(0.9994 - 0.0022 * interference - band * 0.05 - hit * 0.03,
		random(vec2(floor(uv.x / unit * mix(8.0, 26.0, random(vec2(line, frame + 5.0))) + random(vec2(frame, line))), line) + frame * vec2(3.0, 11.0)));
	light += scratch * random(vec2(FRAGCOORD.x, line)) * (0.45 * strength + 0.35 * hit);
	// It gets darker and never brighter, so that a barrage doesn't flash.
	light *= 1.0 - 0.30 * hit;

	// Magnets pulled at the tube, so its colors are off near the rim, another way on each side.
	float around = atan(off.y, off.x) + 0.6 * sin(TIME * 0.13);
	float turn = 1.1 * thick * sin(around * 2.0);
	tint = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * tint;
	tint += vec2(cos(around), sin(around)) * thick * 0.14 * (0.25 + light);

	// Without a clean signal the colors turn, and then they are lost.
	float lost = hit * 2.2 * sin(line * 0.06 + TIME * 7.0);
	tint = mat2(vec2(cos(lost), sin(lost)), vec2(-sin(lost), cos(lost))) * tint;
	tint *= 1.0 - smoothstep(0.35, 0.90, hit) * 0.85;

	// Colors of old tape: paler blacks, a little less color.
	light = mix(light, light * 0.90 + 0.05, strength);
	tint *= mix(1.0, 0.86, strength);
	vec3 color = to_color(vec3(light, tint));
	color *= mix(vec3(1.0), vec3(1.0, 1.02, 0.94), strength);

	// Glass bends red less than blue, so edges get colored fringes near the rim.
	vec2 split = off * vec2(unit, 1.0) * thick * 0.011;
	vec3 plain = to_color(got);
	color.r += textureLod(screen, uv - split, blur).r - plain.r;
	color.b += textureLod(screen, uv + split, blur).b - plain.b;

	// Light scatters in the glass. The blurred copies of the picture get larger and fainter.
	vec3 shine = vec3(0.0);
	for (int i = 0; i < 3; i++) {
		shine += max(textureLod(screen, bent, 3.0 + float(i)).rgb - 0.22, 0.0) * (0.5 - 0.12 * float(i));
	}
	color += shine * vec3(1.0, 0.94, 0.86) * glow * 0.75 * present();

	// The tube: dark gaps between lines, less so where it is bright, and stripes of phosphor.
	float across = abs((mod(FRAGCOORD.y, pitch) + 0.5) / pitch - 0.5) * 2.0;
	color *= 1.0 - across * mix(0.62, 0.24, clamp(light, 0.0, 1.0)) * strength;
	float stripe = mod(floor(FRAGCOORD.x), 3.0);
	vec3 phosphor = 1.0 - min(abs(vec3(0.0, 1.0, 2.0) - stripe), 1.0);
	color *= mix(vec3(1.0), vec3(0.82) + phosphor * 0.54, strength);
	color *= 1.0 + 0.24 * strength;
	// A faint bar rolls down, slowly enough not to flicker.
	color *= 1.0 + 0.035 * strength * sin((SCREEN_UV.y - TIME * 0.09) * 6.2832);

	// The corners are round and darker.
	color *= 1.0 - 0.62 * strength * smoothstep(0.35, 2.0, dot(off, off));
	vec2 side = abs(off) * vec2(1.0 / unit, 1.0);
	vec2 past = max(side - vec2(1.0 / unit, 1.0) + 0.07, 0.0);
	color *= mix(1.0, smoothstep(0.075, 0.065, length(past)), smoothstep(0.0, 0.3, strength));

	// Its rim is bowed. In the middle of each side it touches the window.
	vec2 bowed = abs(off) * (1.0 + BOW * glass * present() * off.yx * off.yx);
	vec2 inside = smoothstep(vec2(0.0), vec2(0.006 * unit, 0.006), 1.0 - bowed);
	color *= mix(1.0, inside.x * inside.y, step(0.001, glass) * present());
	// A lamp somewhere behind the player, in the upper left of the glass.
	vec2 lamp = (off - vec2(-0.55, -0.62)) * vec2(0.75, 1.25);
	color += vec3(0.80, 0.95, 1.0) * 0.075 * glass * present() * pow(max(1.0 - dot(lamp, lamp), 0.0), 2.0);

	// The phosphor still shines from the frame before.
	color = max(color, (textureLod(last_frame, SCREEN_UV, 0.0).rgb - 0.004) * kept * present());

	COLOR = vec4(max(color, 0.0), 1.0);
}
