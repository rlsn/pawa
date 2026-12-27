#include "springs.gdshaderinc"
#include "zen.gdshaderinc"
// Carry colour in broad masses across soil, stubble and tall blades.
float gust_bank(vec2 rotated, float coast) {
	float bank = vnoise(rotated*vec2(0.105,0.177));
	if (coast>0.0) bank = mix(bank,vnoise(rotated*vec2(0.055,0.208)),coast);
	return bank;
}
// At the edge of a dune colony, sand crosses the bank in small channels
// and leaves groups of runners between them. Keep the large bare beach and
// the mature centre intact. Soil and blades use identical world coordinates.
float dune_grass(vec2 p, float h) {
	vec2 wind = mat2(vec2(0.93,-0.37),vec2(0.37,0.93))*p;
	vec2 drift = vec2(vnoise(wind*vec2(0.39,0.68)),vnoise(wind*vec2(0.54,0.38)+1.7))-0.5;
	vec2 uv = (p+drift*1.54-coast_origin)/vec2(textureSize(coast_field,0));
	float bank = textureLod(coast_field,uv,0.0).r;
	float runners = vnoise(wind*vec2(1.6,2.95)+drift*1.2);
	float edge = 4.0*bank*(1.0-bank);
	float bed = bank+edge*((runners-0.5)*0.64+drift.x*0.29);
	return smoothstep(1.45,4.05,h)*clamp(bed,0.0,1.0);
}
float track_margin(vec2 p, float d) {
	float spread = vnoise(p*0.18+vec2(0.36,0.77));
	return d+0.92*(spread-0.5)+0.31*(vnoise(p*0.72)-0.5);
}
vec3 pasture(vec2 p, float shade, vec3 weights, float zen, vec3 flowers) {
	float bank = vnoise(p * 0.040) * 0.76 + vnoise(p * 0.105) * 0.24;
	vec3 c = mix(vec3(0.285,0.449,0.336),vec3(0.478,0.557,0.337),smoothstep(0.16,0.85,bank));
	c = mix(c, vec3(0.205,0.386,0.324), shade*0.74);
	if (zen>0.0) c = mix(c,zen_turf(flowers)*mix(vec3(1.0),vec3(1.07,1.08,1.035),night),zen);
	vec3 moss = mix(vec3(0.09,0.301,0.216),vec3(0.259,0.481,0.191),smoothstep(0.14,0.86,bank));
	// Match the golden spinifex tufts. Ground, stubble and blades share the
	// same ochre banks all the way out to the last grass LOD.
	vec3 marram = vec3(0.0);
	if (weights.b > 0.0) {
		// Connected drifts of olive, wheat and straw, a few metres across.
		// Root and tip colour follow the same windward slope, not a blade ID.
		vec2 wind = mat2(vec2(0.93,-0.37),vec2(0.37,0.93))*p;
		float pocket = vnoise(wind*vec2(0.084,0.154)+bank*1.23);
		float sun = smoothstep(0.21,0.80,bank*0.54+pocket*0.46);
		vec3 wheat = mix(vec3(0.333,0.369,0.090),vec3(0.479,0.435,0.092),smoothstep(0.0,0.54,sun));
		marram = mix(wheat,vec3(0.59,0.49,0.154),smoothstep(0.55,1.0,sun));
		marram = mix(marram,vec3(0.239,0.286,0.090),smoothstep(0.06,0.70,shade));
	}
	if (weights.g > 0.0) {
		moss = mix(moss,vec3(0.082,0.253,0.215),shade*0.80);
		moss *= mix(vec3(0.83,0.90,1.01),vec3(1.22,1.11,0.96),canopy_light(p));
	}
	return (c*max(0.0,1.0-weights.g-weights.b)+moss*weights.g+marram*weights.b) * mix(vec3(1.0),vec3(0.70,0.88,1.07),night);
}
float trail_edge(vec2 p, float f) {
	return f + (vnoise(p*0.43)-0.5)*0.17 + (vnoise(p*1.4)-0.5)*0.038;
}
