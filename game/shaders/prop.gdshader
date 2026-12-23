shader_type spatial;
render_mode specular_disabled;
#include "toon.gdshaderinc"
// vertex colour rgb = paint, a = 1 plain, <1 = wind weight (1-a), 0 = emissive at night
uniform float flash = 0.0;
varying float glow;
varying vec3 vc;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vc = COLOR.rgb; glow = step(COLOR.a, 0.02);
	float sway = (1.0 - COLOR.a) * (1.0 - glow);
	VERTEX.x += sway * sin(gt * 1.6 + w.x * 0.13 + w.z * 0.17) * 0.35;
	VERTEX.z += sway * cos(gt * 1.2 + w.z * 0.15) * 0.22;
}
void fragment() {
	ALBEDO = mix(vc, vc * 0.72, wet * 0.7);
	EMISSION = vc * glow * (0.3 + 1.6 * night);
	ROUGHNESS = 1.0;
}
void light() { DIFFUSE_LIGHT += toon_light(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR); }
