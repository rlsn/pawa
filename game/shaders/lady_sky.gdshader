shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled, blend_mix;
#include "toon.gdshaderinc"
// The sky over her lake. act: 1 the golden hour, 2 midnight with a black sun, 3 the sun in full bloom, 4 the morning after. Anything between fades.
uniform float k = 0.0;
uniform float act = 1.0;
uniform float now = 0.0;
uniform float surge = 0.0;      // a moment of too much light
varying vec3 dir;
void vertex() { dir = VERTEX; }
float fbm(vec2 p) { return vnoise(p) * 0.55 + vnoise(p * 2.1 + 7.0) * 0.28 + vnoise(p * 4.3 + 3.0) * 0.17; }
float line(float d, float w) { float f = fwidth(d) + 1e-5; return 1.0 - smoothstep(w, w + f * 1.5, abs(d)); }
vec3 grad(float y, vec3 a, vec3 b, vec3 c) { return y < 0.32 ? mix(a, b, smoothstep(0.0, 0.32, y)) : mix(b, c, smoothstep(0.32, 0.95, y)); }
void fragment() {
	vec3 d = normalize(dir); float y = max(d.y, 0.0);
	float w1 = clamp(2.0 - act, 0.0, 1.0), w2 = clamp(1.0 - abs(act - 2.0), 0.0, 1.0), w3 = clamp(1.0 - abs(act - 3.0), 0.0, 1.0), w4 = clamp(act - 3.0, 0.0, 1.0);
	vec3 c = grad(y, vec3(1.0, 0.62, 0.34), vec3(0.95, 0.52, 0.55), vec3(0.36, 0.36, 0.66)) * w1 + grad(y, vec3(0.42, 0.16, 0.34), vec3(0.11, 0.07, 0.25), vec3(0.02, 0.02, 0.09)) * w2
		+ grad(y, vec3(1.0, 0.70, 0.30), vec3(0.88, 0.26, 0.14), vec3(0.30, 0.04, 0.12)) * w3 + grad(y, vec3(1.0, 0.90, 0.78), vec3(0.74, 0.86, 0.98), vec3(0.36, 0.62, 0.92)) * w4;
	// long painted clouds, lit from below
	vec2 cp = vec2(atan(d.x, -d.z) * 1.6, d.y * 7.0) + vec2(now * 0.012, 0.0); float n = fbm(cp * vec2(1.6, 1.0) + fbm(cp * 0.7) * 1.4), cl = smoothstep(0.50, 0.62, n) * smoothstep(0.0, 0.08, d.y) * smoothstep(0.75, 0.25, d.y);
	vec3 cc = mix(vec3(1.0, 0.80, 0.58), vec3(0.66, 0.34, 0.52), smoothstep(0.55, 0.85, n)) * w1 + vec3(0.20, 0.10, 0.30) * w2 + mix(vec3(1.0, 0.72, 0.34), vec3(0.55, 0.08, 0.12), smoothstep(0.52, 0.8, n)) * w3 + vec3(1.0, 0.98, 0.95) * w4;
	c = mix(c, cc, cl * (0.85 * w1 + 0.7 * w2 + 0.8 * w3 + 0.6 * w4));
	// stars, and the lines somebody drew between them
	vec2 sp = d.xz / (0.4 + y) * 46.0; float st = hash21(floor(sp)); vec2 sf = fract(sp) - 0.5;
	c += vec3(1.0, 0.92, 0.78) * step(0.94, st) * smoothstep(0.16, 0.0, length(sf)) * (0.6 + 0.4 * sin(now * 3.0 + st * 90.0)) * smoothstep(0.02, 0.2, y) * (w2 * 1.4 + w1 * 0.25 * smoothstep(0.4, 0.8, y));
	// the sun, straight ahead over the water. At midnight it is black and burns at the rim, in the end it is a flower
	vec3 s = normalize(vec3(0.0, mix(mix(0.20, 0.40, w2), 0.46, w3), -1.0)), sx = vec3(1.0, 0.0, 0.0), sy = cross(sx, s); vec2 q = vec2(dot(d, sx), dot(d, sy)); float r = length(q), a = atan(q.y, q.x), ahead = step(0.0, dot(d, s));
	c += ahead * (vec3(1.0, 0.72, 0.36) * exp(-r * 3.2) * (0.75 * w1 + 0.4 * w4) + vec3(1.0, 0.36, 0.14) * exp(-r * 2.6) * 0.55 * w2 + vec3(1.0, 0.80, 0.42) * exp(-r * 1.9) * 0.9 * w3);
	c = mix(c, vec3(1.0, 0.95, 0.80), ahead * (1.0 - smoothstep(0.095, 0.10, r)) * (w1 + w4 * 0.7));
	float cor = pow(0.5 + 0.5 * sin(a * 9.0 + now * 0.25 + 1.6 * sin(a * 4.0 - now * 0.17)), 2.0), corona = exp(-max(r - 0.15, 0.0) * mix(17.0, 5.0, cor)) * step(0.148, r);
	c = mix(c, vec3(1.0, 0.72, 0.42), ahead * clamp(corona * 0.95, 0.0, 1.0) * w2); c = mix(c, vec3(0.015, 0.0, 0.03), ahead * (1.0 - smoothstep(0.146, 0.150, r)) * w2); c = mix(c, vec3(1.0, 0.96, 0.86), ahead * line(r - 0.152, 0.0022) * w2);
	// a clockwork of fine gold lines that fills the sky and turns, one wheel against the other
	float t = now * 0.05, m = 0.0;
	for (int i = 0; i < 4; i++) { float fi = float(i), rr = 0.24 + fi * 0.165, sg = mod(fi, 2.0) * 2.0 - 1.0, aa = a + t * sg * (2.2 - fi * 0.4), nn = 12.0 + fi * 6.0; m += line(r - rr, 0.0014) + line(r - rr - 0.014, 0.0007) + line(r - rr - 0.075 * abs(sin(aa * nn * 0.5)), 0.0013) * step(rr, r) + line((fract(aa / 6.28318 * nn * 2.0) - 0.5) * 6.28318 * r / nn * 0.5, 0.0012) * step(rr - 0.028, r) * step(r, rr); }
	c += vec3(1.0, 0.72, 0.34) * min(m, 1.0) * ahead * (0.70 * w2 + 0.95 * w3) * smoothstep(0.0, 0.05, d.y);
	if (w3 > 0.01) for (int i = 0; i < 3; i++) {      // petals of fire, row behind row
		float fi = float(2 - i), aa = a + t * (1.0 + fi) * (mod(fi, 2.0) * 2.0 - 1.0) + fi * 0.13, pt = abs(cos(aa * (6.0 + fi * 2.0))), rr = (0.20 + 0.10 * fi) * (0.62 + 0.38 * pow(pt, 0.6)) * (1.0 + 0.03 * sin(now * 1.4 + fi)) * smoothstep(2.0, 3.0, act + 0.0);
		vec3 pc = mix(vec3(1.0, 0.40, 0.12), vec3(1.0, 0.86, 0.50), clamp(1.0 - r / max(rr, 0.01) * 0.9 + 0.12 * fi, 0.0, 1.0)); c = mix(c, pc, ahead * (1.0 - smoothstep(rr - 0.004, rr, r)) * 0.86 * w3); c = mix(c, vec3(1.0, 0.95, 0.75), ahead * line(r - rr, 0.002) * w3);
	}
	c = mix(c, vec3(1.0, 0.97, 0.88), ahead * (1.0 - smoothstep(0.085, 0.09, r)) * w3);
	ALBEDO = c + vec3(1.0, 0.85, 0.6) * surge; ALPHA = k;
}
