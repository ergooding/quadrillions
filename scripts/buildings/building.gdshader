// The models of buildings and units. What art/kit.py stores in a model:
// COLOR = square root of the color, UV = (light, gloss), UV2 = (tinted, alive).
// Flesh has 1 for alive, and slime a little less, so that it has no veins.
// COLOR.a = the tile of its texture, from 100 on one of the four materials in
// materials.gdshaderinc, 254 for a hole, or 255 for none, and CUSTOM0 = the spot on that tile. Its third number is
// the harm from which this part has come off, or below 0 for what shows from then on.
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
// How damaged a building is, from 0 to 1, and which pattern the damage has. Units and enemies
// have the same two in INSTANCE_CUSTOM, and whether they are natives, who have no metal.
uniform float harm = 0.0;
uniform float harm_pattern = 0.0;

// Whether its flesh breathes and ripples by itself. What walks has movements of its own.
uniform float ripples = 1.0;

// What to multiply colors with, half of 255 being 1. Alpha is light of its own. See art/textures.py.
uniform sampler2DArray skins : filter_nearest_mipmap, repeat_enable;

const vec3 PLAN = vec3(0.25, 0.75, 1.0);
const vec3 WELD = vec3(1.0, 0.55, 0.15);
const vec3 BARE_METAL = vec3(0.34, 0.33, 0.32);
const vec3 EMBER = vec3(1.0, 0.22, 0.02);
// True for rocks and the like.
uniform bool is_scenery = false;
// Somebody who is slowed, poisoned or stunned, see SwarmBody.
const vec3 CHILLED = vec3(0.30, 0.74, 1.10);
const vec3 POISONED = vec3(0.45, 0.95, 0.15);
const vec3 STUNNED = vec3(0.75, 0.68, 1.0);
const vec3 WOUND = vec3(0.16, 0.008, 0.006);
// Damage is drawn in squares, this many per cell.
const float HARM_PIXELS = 24.0;
// The same as in ground.gdshader.
const float PIXELS = 16.0;

#include "res://scripts/effects/crowd_shade.gdshaderinc"
#include "res://scripts/effects/fluid.gdshaderinc"
#define FOUR_MATERIALS
#include "res://scripts/effects/materials.gdshaderinc"
#include "res://scripts/effects/cel.gdshaderinc"

varying vec3 at;
// Where it is on the map, and how high above the ground.
varying vec3 place;
varying float alive;
varying vec3 side;
// How damaged it is, which pattern, and how large its model is drawn.
varying flat vec3 hurt;
varying flat float native;
// Which of the three, each 0 or 1.
varying flat vec3 touched;
varying vec2 tile;
varying flat float skin_of;
// The tile of the four materials, or -1.
varying flat float layer;
// 1 for what is open: a muzzle, a doorway, a mouth. No light falls on it, so it doesn't look flat.
varying flat float hollow;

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
	tile = CUSTOM0.xy;
	skin_of = floor(COLOR.a * 255.0 + 0.5);
	native = INSTANCE_CUSTOM.b;
	touched = mod(floor(vec3(1.0, 0.5, 0.25) * (INSTANCE_CUSTOM.a + 0.1)), 2.0);
	hurt = vec3(max(harm, INSTANCE_CUSTOM.r), harm_pattern + INSTANCE_CUSTOM.g, length(MODEL_MATRIX[0].xyz));
	// Flesh breathes.
	VERTEX += NORMAL * ripples * alive * (1.0 - UV.x) * 0.018 * sin(TIME * 2.2 + VERTEX.x * 3.0 + VERTEX.y * 2.0);
	// Now and then a ripple runs through it.
	float wave = sin(TIME * 1.7 - VERTEX.y * 5.0 + VERTEX.z * 4.0 + VERTEX.x * 2.0);
	VERTEX += NORMAL * ripples * step(0.8, alive) * (1.0 - UV.x) * 0.030 * pow(max(wave, 0.0), 8.0);
	layer = skin_of >= MADE_FROM && skin_of < 250.0 ? skin_of - MADE_FROM : -1.0;
	hollow = abs(skin_of - 254.0) < 0.5 ? 1.0 : 0.0;
	if (layer > LAST_CLOTH) {
		// Clay is pressed by hand, and touched again for every picture, like in stop motion.
		float frame = floor(TIME * TOUCHES);
		vec3 p = VERTEX * 5.0;
		VERTEX += LUMPS * vec3(sin(p.y * 2.1 + p.z * 1.3), sin(p.x * 1.7 + p.z * 2.3), sin(p.x * 2.2 + p.y * 1.9));
		VERTEX += TOUCH * vec3(sin(p.y * 3.0 + frame * 2.4), sin(p.z * 3.0 + frame * 4.1), sin(p.x * 3.0 + frame * 3.3));
	} else if (layer > LAST_WOOD) {
		// Cloth stirs in the wind.
		VERTEX += 0.012 * vec3(sin(TIME * 3.1 + VERTEX.y * 6.0), 0.0, sin(TIME * 2.3 + VERTEX.x * 7.0 + VERTEX.y * 4.0));
	}
	float loose = CUSTOM0.z;
	if (loose != 0.0) {
		if ((hurt.x > abs(loose) - 0.0005) == (loose > 0.0)) {
			VERTEX = vec3(0.0);   // nothing is left to draw
		} else if (loose > 0.0 && loose < 0.99 && hurt.x > loose - 0.10) {
			// It is about to: it hangs down and rattles.
			float slack = (hurt.x - loose + 0.10) * 10.0;
			VERTEX.y -= 0.05 * slack;
			VERTEX += 0.018 * slack * sin(vec3(31.0, 37.0, 29.0) * TIME + loose * 90.0);
		}
	}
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
	vec4 painted = vec4(0.0);
	// How much of it is bare metal, which mirrors.
	float bare = 0.0;
	// How much of that is polished, and not just brushed.
	float polish = 0.0;
	vec3 smooth_normal = NORMAL;
	made_of = layer;
	fibre = vec3(0.0);
	if (layer > PLAIN) {
		vec2 spot = tile;
		if (layer > LAST_CLOTH) {
			float frame = floor(TIME * TOUCHES);
			spot += 0.006 * vec2(sin(frame * 12.9), cos(frame * 7.7));
		}
		vec4 surface = texture(made, vec3(spot, layer));
		// Which way the tile lies on it.
		vec3 dx = dFdx(VERTEX);
		vec3 dy = dFdy(VERTEX);
		vec2 du = dFdx(tile);
		vec2 dv = dFdy(tile);
		vec3 across = dx * dv.y - dy * du.y;
		vec3 along = dy * du.x - dx * dv.x;
		float size = max(dot(across, across), dot(along, along));
		if (size > 1e-20) {
			across *= inversesqrt(size);
			along *= inversesqrt(size);
			// What is finer than the picture fades out, or a crowd would sparkle.
			float near = smoothstep(0.03, 0.006, length(fwidth(tile)));
			vec2 lean = (surface.rg * 2.0 - 1.0) * RELIEF * mix(0.35, 1.0, near) * (is_flesh(layer) ? DENTS : 1.0);
			NORMAL = normalize(NORMAL * sqrt(max(1.0 - dot(lean, lean), 0.05)) + across * lean.x + along * lean.y);
			fibre = normalize((abs(layer - 4.0) < 0.5 ? along : across) + 1e-6);
		}
		color *= mix(1.0, surface.b * 2.0, 0.9);
		if (layer < STEEL + 0.5) {
			bare = 1.0;
			polish = max(clamp(surface.a * 2.0 - 1.0, 0.0, 1.0), EDGES * step(0.88, UV.y));
			color *= 0.66;
		} else if (layer < ENAMEL + 0.5) {
			bare = surface.a * 0.95;
			color = mix(color * vec3(1.18, 1.32, 1.0), vec3(0.42, 0.40, 0.38), bare);
		} else if (layer < LAST_METAL) {
			float grime = clamp(1.0 - surface.a * 2.0, 0.0, 1.0);
			polish = clamp(surface.a * 2.0 - 1.0, 0.0, 1.0);
			bare = 0.90 * (1.0 - grime * 0.85);
			color = mix(color, color * vec3(0.55, 0.40, 0.30), grime * 0.7);
		} else if (layer > LAST_STONE) {
			// The markings of a hide.
			float mark = surface.a * 2.0 - 1.0;
			color = mix(color, mark < 0.0 ? color * MARKED : color * (1.0 + PALER) + 0.08, abs(mark));
		}
	} else if (skin_of < MADE_FROM) {
		painted = texture(skins, vec3(tile, skin_of));
		color *= painted.rgb * 2.0;
	} else {
		// Mottled in squares, like the ground.
		vec3 square = (floor(at * hurt.z * PIXELS + 0.37) + 0.5) / PIXELS;
		float mottle = 0.6 * grain(square * 3.1) + 0.4 * grain(square * 11.0);
		color *= 0.90 + 0.10 * (step(0.42, mottle) + step(0.60, mottle));
	}
	float crowd = floor(crowd_light(place.xz, place.y) * 4.0 + 0.5) / 4.0;
	color *= mix(crowd, 1.0, UV.x);
	color = vivid(color, 1.35) * 1.15;
	ROUGHNESS = 1.0 - UV.y;
	if (alive > 0.8 && UV.x < 0.5 && layer < PLAIN) {
		// Wet flesh glistens.
		ROUGHNESS = 0.12;
		SPECULAR = 0.75;
	}
	float shine = 1.0;
	float ember = 0.0;
	if (hurt.x > 0.01 && hollow < 0.5) {
		vec3 spot = (floor(at * hurt.z * HARM_PIXELS + 0.37) + 0.5) / HARM_PIXELS + hurt.y * 17.0;
		// Units are small, so what is on them is finer.
		spot *= harm > 0.0 ? 1.0 : 2.2;
		bool bleeds = alive > 0.5 || (native > 0.5 && UV2.x > 0.5);
		float scar = 0.65 * grain(spot * 3.3) + 0.35 * grain(spot * 9.0);
		float depth = scar - mix(0.78, 0.44, hurt.x);
		if (UV.x > 0.5) {
			// Lights go out one by one, and the rest flicker. Eyes of units stay.
			float lamp = grain(floor(at * 4.0) * 1.7 + hurt.y * 9.0);
			float shaky = step(0.35, harm) * step(0.55, grain(vec3(TIME * 9.0, lamp * 40.0, 0.0)));
			shine = lamp < harm * 0.75 ? 0.06 : 1.0 - 0.6 * shaky;
		} else if (depth > 0.0) {
			bare = 0.0;
			crowd *= 0.2;
			if (harm > 0.0 && depth > 0.15 && FRONT_FACING) {
				// A hole. What shows is the inside of the shell.
				discard;
			}
			if (bleeds) {
				color = depth > 0.05 ? WOUND : color * 0.5;
				ROUGHNESS = 0.25;
			} else {
				color *= depth > 0.05 ? 0.13 : 0.42;
				ROUGHNESS = 0.95;
			}
			ember = harm > 0.0 ? step(0.128, depth) : 0.0;
		} else if (!bleeds && native < 0.5 && grain(spot * vec3(5.0, 26.0, 5.0)) > mix(1.0, 0.76, hurt.x)) {
			color = mix(color, BARE_METAL, 0.7);
			bare = max(bare, 0.6 * step(PLAIN, layer) * step(layer, LAST_METAL));
		}
	}
	if (fluid_size > 0.0 && UV.x < 0.5 && place.y < 2.4) {
		// What stands or walks in it is wet from below, and walls from what hit them. A building
		// closes its own ground, so look beside it.
		vec3 faces = (INV_VIEW_MATRIX * vec4(smooth_normal, 0.0)).xyz;
		vec4 fluid = fluid_at(place.xz + faces.xz * 0.30);
		vec4 hit = fluid_on_wall(place.xz - faces.xz * 0.05);
		vec3 square = floor(place * PIXELS) / PIXELS;
		// It runs down in strings.
		float strings = grain(vec3(square.x * 6.0, square.y * 0.9, square.z * 6.0));
		float soaked = step(place.y + strings * 0.25, min(sqrt(fluid.a) * 2.1, 0.75) * step(0.004, fluid.a));
		float splashed = step(1.0 - sqrt(hit.a) * 1.9 + place.y * 0.10, strings);
		float is_wet_here = max(soaked, splashed);
		vec3 wet = soaked > 0.5 ? fluid.rgb : hit.rgb;
		color = mix(color, fluid_color(wet, 0.2) + color * 0.12, is_wet_here * 0.85);
		ROUGHNESS = mix(ROUGHNESS, 0.15, is_wet_here);
		bare *= 1.0 - 0.8 * is_wet_here;
	}
	float light_of = max(color.r, max(color.g, color.b));
	color = mix(color, CHILLED * (light_of * 0.7 + 0.18), touched.x * 0.7);
	color = mix(color, POISONED * (light_of * 0.7 + 0.12), touched.y * (0.45 + 0.15 * sin(TIME * 6.0 + hurt.y * 40.0)));
	SPECULAR = 0.35;
	ROUGHNESS = is_scenery ? SCENERY : min(ROUGHNESS, OUTLINED);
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
			EMISSION = color * UV.x * 1.15 * pulse * shine;
			glint_color = mix(vec3(1.0), color * 2.2, bare);
			if (layer > PLAIN) {
				float rim = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 4.0);
				float mirrors = 0.0;
				vec3 facing = NORMAL;
				if (layer < LAST_METAL) {
					facing = normalize(mix(smooth_normal, NORMAL, mix(0.45, 0.20, polish)));
					mirrors = layer < STEEL + 0.5 ? bare * (1.0 + rim * 0.5) : 0.95 * bare;
					mirrors += layer > ENAMEL - 0.5 && layer < ENAMEL + 0.5 ? (0.13 + rim * 0.35) * (1.0 - bare) : 0.0;
				} else if (layer < LAST_WOOD) {
					// Oiled.
					mirrors = 0.05 + rim * 0.40;
				} else if (is_wet(layer)) {
					mirrors = 0.06 + rim * 0.4;
				} else if (layer > LAST_WOOD && layer < LAST_CLOTH) {
					// The fuzz of cloth against the light.
					EMISSION += color * rim * 0.45 * MIRROR;
				}
				if (mirrors > 0.0) {
					vec3 seen = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, facing), 0.0)).xyz;
					// Plates are never quite flat, so what they mirror bends, and slides as one looks around.
					seen += vec3(0.25, 0.42, 0.25) * step(layer, LAST_METAL) * vec3(
						sin(place.x * 2.3 + place.y * 3.1), sin(place.x * 3.4 - place.z * 2.3 + place.y * 4.6),
						sin(place.z * 2.1 - place.y * 1.5));
					vec3 mirrored = around(seen);
					if (layer < STEEL + 0.5 || (layer > ENAMEL + 0.5 && layer < LAST_METAL)) {
						mirrored = mix(around_brushed(seen) * BRUSHED, mirrored * 1.1 + POLISHED, polish);
					}
					EMISSION += mirrored * mix(vec3(1.0), color * 1.5 + 0.07, bare) * mirrors * MIRROR * crowd;
				}
				ALBEDO *= 1.0 - 0.72 * bare;
			}
			if (hollow > 0.5) {
				ALBEDO = vec3(0.0);
				EMISSION = COLOR.rgb * COLOR.rgb * 0.25;
				SPECULAR = 0.0;
				ROUGHNESS = OUTLINED;
			}
			// What is pumped through circuits.
			EMISSION += painted.rgb * painted.a * (0.55 + 0.45 * sin(TIME * 5.0 - (tile.x + tile.y) * 40.0));
			EMISSION += STUNNED * touched.z * 0.8 * step(0.45, fract(sin(floor(TIME * 24.0) + hurt.y * 90.0) * 43758.5));
			EMISSION += EMBER * ember * (0.35 + 1.3 * grain(vec3(at.xz * 7.0, TIME * 1.5)));
		} else {
			// Looking into an unfinished shell.
			NORMAL = -NORMAL;
			ALBEDO = vec3(0.03, 0.032, 0.04);
			EMISSION = WELD * 0.12 * edge;
		}
		EMISSION += WELD * edge * (0.25 + 1.5 * heat * flicker);
	}
}
