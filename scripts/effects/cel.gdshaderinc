// The comic look: light falls in hard steps instead of fading over a surface, shade is cool,
// and what is glossy has one hard glint. Whatever includes this is lit that way. Outlines draws
// the lines. They tell models from the ground by ROUGHNESS, so units and buildings stay at
// OUTLINED or below, trees and rocks at SCENERY, and the ground and grass above it. What is glossy but no model, like wet ground, stays at a
// ROUGHNESS of 1 and defines CEL_ROUGHNESS, which is how rough the light finds it.
#ifndef CEL_ROUGHNESS
#define CEL_ROUGHNESS ROUGHNESS
#endif

// With FOUR_MATERIALS defined, and materials.gdshaderinc included before this, what is metal, wood,
// cloth or clay is lit in its own way.
const float OUTLINED = 0.9;
// The same for trees and rocks, which mist may cover. mist.gdshader tells them from units and buildings.
const float SCENERY = 0.94;

// How much of the light falls on what is turned halfway away from it.
const float HALF_LIGHT = 0.34;
const float SUNLIGHT = 0.95;
const float GLINT = 0.34;
const vec3 SHADE = vec3(0.03, 0.05, 0.14);

// Stronger colors, by how much.
vec3 vivid(vec3 plain, float strength) {
	return max(mix(vec3(dot(plain, vec3(0.30, 0.55, 0.15))), plain, strength), vec3(0.0));
}

void light() {
#ifdef FOUR_MATERIALS
	if (made_of > PLAIN) {
		vec3 lands;
		vec3 gleam;
		made_light(made_of, fibre, glint_color, NORMAL, LIGHT, VIEW, lands, gleam);
		float open = smoothstep(0.4, 0.6, ATTENUATION);
		DIFFUSE_LIGHT += lands * open * LIGHT_COLOR / PI + (1.0 - lands * open) * SHADE;
		SPECULAR_LIGHT += gleam * open * LIGHT_COLOR / PI;
	} else {
#endif
	float facing = dot(NORMAL, LIGHT);
	// What the sun only grazes counts as turned away, because shadows are speckled there.
	float lit = step(0.12, facing) * HALF_LIGHT + step(0.42, facing) * (1.0 - HALF_LIGHT);
	lit *= step(0.5, ATTENUATION);
	DIFFUSE_LIGHT += lit * SUNLIGHT * LIGHT_COLOR / PI + (1.0 - lit) * SHADE;
	float glint = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), mix(160.0, 14.0, CEL_ROUGHNESS));
	SPECULAR_LIGHT += step(0.5, glint) * step(CEL_ROUGHNESS, 0.8) * step(0.01, lit) * GLINT * LIGHT_COLOR / PI;
#ifdef FOUR_MATERIALS
	}
#endif
}
