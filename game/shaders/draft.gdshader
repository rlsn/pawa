shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_premul_alpha, depth_draw_never, fog_disabled;
#include "toon.gdshaderinc"
// Air that goes round or up. mode 0: hot air that takes you up, rings and streaks running along a tall tube.
// mode 1: the waterspout over the whirlpool. It ignores the fog, because it is there to be seen from far away.
uniform int mode = 0;
uniform float tall = 100.0;
uniform vec3 hor : source_color = vec3(0.7, 0.85, 1.0);      // what far away things fade into
uniform float far = 860.0;                                   // how far the weather lets you see
varying vec3 wp; varying float up;
float wide(float t) { return 8.0 - 3.5 * smoothstep(0.0, 0.07, t) + 27.0 * t + 62.0 * pow(t, 3.2); }
void vertex() {
	if (mode == 1) {
		up = clamp(VERTEX.y / tall + 0.5, 0.0, 1.0); float y = up * tall;
		VERTEX.xz = VERTEX.xz * wide(up) * (1.0 + 0.05 * sin(y * 0.11 - gt * 5.0));
		VERTEX.xz += vec2(sin(gt * 0.45 + up * 4.6) - sin(gt * 0.45), cos(gt * 0.37 + up * 3.9) - cos(gt * 0.37)) * 15.0 * smoothstep(0.0, 0.5, up);
	}
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	if (mode == 0) {
		float y = (1.0 - UV.y * 2.0) * tall; float ring = smoothstep(0.10, 0.0, abs(fract(y / 9.0 - gt * 0.9) - 0.5) * 2.0);
		float streak = smoothstep(0.62, 0.9, vnoise(vec2(UV.x * 26.0, y * 0.10 - gt * 2.6)));
		float a = clamp(ring * 0.30 + streak * 0.22 + 0.035, 0.0, 1.0) * smoothstep(0.0, 6.0, tall - y);
		ALBEDO = vec3(0.30, 1.0, 0.82) * a; ALPHA = 0.0;      // added to what is behind it
	} else {
		float an = UV.x * 6.28318; float h = pow(up, 0.7) * 30.0;
		float n = vnoise(vec2(cos(an), sin(an)) * 1.6 + vec2(h * 0.7 - gt * 0.9, h * 0.4));
		float s1 = sin(an * 2.0 + h * 1.9 + gt * 4.2 + n * 2.0), s2 = sin(an * 3.0 + h * 3.1 + gt * 6.0 - n * 3.0);
		float foam = smoothstep(0.55, 0.72, s1), thin = smoothstep(0.78, 0.9, s2);
		vec3 c = mix(vec3(0.10, 0.36, 0.52), vec3(0.42, 0.66, 0.80), smoothstep(-0.5, 0.1, s1)); c = mix(c, vec3(0.90, 0.98, 1.0), max(foam, thin * 0.8));
		float a = mix(0.62, 0.92, max(foam, thin)) * smoothstep(1.0, 0.62, up);
		float d = distance(wp, CAMERA_POSITION_WORLD); a *= smoothstep(4.0, 26.0, d);
		c *= mix(1.0, 0.42, night); c = mix(c, hor, 0.2 * smoothstep(200.0, 1300.0, d));
		float q = d / (far * 4.0); a *= exp(-q * q);
		ALBEDO = c * a; ALPHA = a;
	}
}
