#include "springs.gdshaderinc"
// Carry colour in broad masses across soil, stubble and tall blades.
vec3 pasture(vec2 p, float shade) {
	float bank = vnoise(p * 0.040) * 0.76 + vnoise(p * 0.105) * 0.24;
	vec3 c = mix(vec3(0.285,0.449,0.336),vec3(0.478,0.557,0.337),smoothstep(0.16,0.85,bank));
	return mix(c, vec3(0.205,0.386,0.324), shade*0.74) * mix(vec3(1.0),vec3(0.70,0.88,1.07),night);
}
float trail_edge(vec2 p, float f) {
	return f + (vnoise(p*0.43)-0.5)*0.17 + (vnoise(p*1.4)-0.5)*0.038;
}
