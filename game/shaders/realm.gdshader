shader_type spatial;
render_mode specular_disabled;
#include "toon.gdshaderinc"
// The ground of a hidden place. COLOR = paint, COLOR.a = 1 floor, 0 ceiling. UV and UV2.x carry the light of lamps, lava and crystals.
uniform float glow = 1.0;      // how strongly that light shows
uniform float water = 0.0;     // light dancing on the sea floor
varying vec3 wp;
uniform float base = 0.0;       // what the heights of this place are counted from
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 facet = normalize(cross(dFdy(wp), dFdx(wp))); vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); if (dot(facet, n) < 0.0) facet = -facet;
	float big = vnoise(wp.xz * 0.09 + wp.y * 0.05), fine = vnoise(wp.xz * 0.9 + wp.y * 0.7);
	vec3 col = COLOR.rgb * (0.78 + 0.18 * big + 0.06 * step(0.55, fine));
	float cliff = smoothstep(0.80, 0.68, abs(n.y)) + (1.0 - COLOR.a); cliff = clamp(cliff, 0.0, 1.0);
	col = mix(col, col * vec3(0.80, 0.74, 0.86) * (0.8 + 0.25 * step(0.5, fract(wp.y * 0.21 + big * 0.7))), cliff);
	NORMAL = normalize((VIEW_MATRIX * vec4(mix(n, facet, 0.75), 0.0)).xyz);
	vec3 lit = vec3(UV, UV2.x) * 2.0 * glow;
	float shade = 0.72 + 0.28 * facet.y * COLOR.a;
	EMISSION = col * lit * shade * 0.72;
	if (water > 0.0) { vec2 p = wp.xz * 0.22 + gt * 0.05; float c = vnoise(p * 2.0 + gt * 0.35) * vnoise(p * 2.3 - gt * 0.3); EMISSION += vec3(0.35, 0.75, 0.85) * smoothstep(0.34, 0.5, c) * 0.16 * water * smoothstep(8.0, 70.0, wp.y - base) * max(facet.y, 0.0); }
	float lava = smoothstep(0.75, 0.95, COLOR.r) * smoothstep(0.52, 0.42, COLOR.g) * smoothstep(0.3, 0.15, COLOR.b);
	if (lava > 0.0) {
		float plates = vnoise(wp.xz * 0.35 + vec2(gt * 0.05, gt * 0.03)) * 0.65 + vnoise(wp.xz * 0.95 - gt * 0.06) * 0.35;
		col = mix(col, vec3(0.10, 0.04, 0.03), lava); EMISSION = mix(EMISSION, mix(vec3(1.0, 0.22, 0.02), vec3(1.0, 0.72, 0.18), smoothstep(0.45, 0.25, plates)) * mix(1.2, 0.2, smoothstep(0.50, 0.62, plates)), lava);
	}
	ALBEDO = col; ROUGHNESS = 1.0;
}
void light() { DIFFUSE_LIGHT += toon_light(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR); }
