shader_type spatial;
render_mode specular_disabled;
#include "toon.gdshaderinc"
// vertex alpha 0 = emissive panel
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 glow_col : source_color = vec4(1.0, 0.4, 0.4, 1.0);
uniform vec4 aura : source_color = vec4(0.0);
uniform float flash = 0.0;
uniform float dissolve = 0.0;
uniform float fill = 0.0;       // a soft light of their own, so that a face can be read against the sun and at night, see Guise
varying vec3 lp;
uniform bool spring_contrast = false;
uniform vec4 base_coat : source_color = vec4(0.0);
uniform vec4 spring_coat : source_color = vec4(0.0);
void vertex() {
	lp = VERTEX;
	if (spring_contrast && COLOR.a > 0.02) {
		// Match the primary swatch before interpolation. Stripes, eyes and weapons
		// retain their own colours. Run before the flash, frost and oil overlays.
		vec3 c = COLOR.rgb;
		float match_coat = 1.0 - smoothstep(0.012, 0.13, distance(c,base_coat.rgb));
		c = mix(c, spring_coat.rgb, match_coat * spring_coat.a);
		float luma = dot(c, vec3(0.2126,0.7152,0.0722));
		c = mix(vec3(luma), c, 1.26);
		COLOR.rgb = clamp((c - 0.40) * 1.16 + 0.40, 0.038, 0.96);
	}
}
void fragment() {
	float e = step(COLOR.a, 0.02);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 c = mix(COLOR.rgb * tint.rgb, glow_col.rgb, e);
	ALBEDO = mix(c, vec3(1.0), flash);
	EMISSION = glow_col.rgb * e * 1.3 + aura.rgb * aura.a * (0.25 + rim * 1.6) + rim * 0.10 + vec3(flash) * 0.8;
	EMISSION += c * vec3(1.0, 0.95, 0.97) * fill * (1.0 - e) * (1.0 - flash);
	if (spring_contrast) {
		// A narrow warm edge and some local fill keep the shadow side readable.
		EMISSION += (1.0 - e) * (1.0 - flash) *
			(c * (0.054 + 0.31 * night) + vec3(0.54,0.16,0.045) * rim);
	}
	if (dissolve > 0.0) { float n = vnoise(lp.xy * 7.0 + lp.z * 5.0); if (n < dissolve) discard; EMISSION += glow_col.rgb * step(n, dissolve + 0.08) * 2.0; }
	ROUGHNESS = 1.0;
}
void light() {
	vec3 lit = toon_light(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR);
	// Preserve the saturated midtones on sun-facing facets at midday.
	if (spring_contrast) lit *= mix(0.78, 1.0, night);
	DIFFUSE_LIGHT += lit;
}
