shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_premul_alpha, fog_disabled, shadows_disabled;
#include "toon.gdshaderinc"
#include "height.gdshaderinc"
uniform vec4 col : source_color = vec4(1.0);
uniform int mode = 0;      // 0 pool, 1 fire, 2 ring/field, 3 telegraph, 4 beam-line telegraph
uniform float prog = 0.0;
uniform float seed = 0.0;
uniform float foe = 0.0;   // 1 = it hurts you, so its true edge is always there
uniform float hug = 1.0;   // 1 = drape over terrain
varying vec2 u; varying vec3 w;
void vertex() {
	u = UV * 2.0 - 1.0;
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (hug > 0.5) { p.y = max(p.y - 1.2, hsample(p.xz)) + 0.12; }
	w = p;
	// Drawn where it lies but tested a little nearer, so a bump between two vertices cannot bite a hole in a warning.
	vec4 v = VIEW_MATRIX * vec4(p, 1.0); v.xyz *= 1.0 - min(0.3 / max(length(v.xyz), 0.5), 0.3);
	POSITION = PROJECTION_MATRIX * v;
}
void fragment() {
	float r = length(u); float a = 0.0; vec3 c = col.rgb; float add = 0.0;
	float edge = 0.82 + 0.16 * vnoise(vec2(atan(u.y, u.x) * 2.2 + seed, seed * 3.0 + gt * 0.2));
	if (mode == 0) {
		a = smoothstep(edge, edge - 0.05, r) * 0.72; float b = vnoise(w.xz * 2.2 + gt * 0.5);
		c = mix(c * 0.75, c * 1.35, step(0.62, b)); c = mix(c, vec3(1.0), smoothstep(0.05, 0.0, abs(r - edge + 0.07)) * 0.35);
	} else if (mode == 1) {
		float n = vnoise(w.xz * 1.7 + vec2(0.0, -gt * 1.8)) * 0.6 + vnoise(w.xz * 4.0 + gt * 2.0) * 0.4;
		a = smoothstep(edge, edge - 0.25, r) * smoothstep(0.25, 0.6, n + 0.15); c = mix(vec3(1.0, 0.25, 0.05), vec3(1.0, 0.85, 0.3), smoothstep(0.45, 0.75, n)); add = 0.75;
	} else if (mode == 2) {
		a = smoothstep(1.0, 0.98, r) * (smoothstep(0.88, 0.99, r) * 0.9 + 0.12 + 0.12 * step(0.6, fract(r * 4.0 - gt * 0.6))); add = 0.6;
	} else {
		float sweep = mode == 4 ? step(abs(u.y), prog) : step(r, prog); float inb = mode == 4 ? 1.0 : smoothstep(1.0, 0.985, r);
		float rim = mode == 4 ? smoothstep(0.9, 0.96, max(abs(u.x), abs(u.y))) : smoothstep(0.93, 0.97, r);
		a = inb * (0.16 + 0.26 * sweep + rim * 0.8); add = 0.35;
	}
	if (mode < 3) {
		a *= prog; float ring = smoothstep(0.935, 0.95, r) * smoothstep(1.0, 0.99, r) * mix(0.3, 0.95, foe);
		c = mix(c, mix(c, vec3(1.0, 0.16, 0.22), foe), step(a, ring)); a = max(a, ring); add = mix(add, 0.3, step(a, ring + 0.001));
	}
	a *= col.a;
	ALBEDO = c * a; ALPHA = a * (1.0 - add);
}
