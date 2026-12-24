shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
#include "toon.gdshaderinc"
uniform vec3 sun_dir = vec3(0.4, 0.6, 0.3);
uniform vec3 top_col : source_color = vec3(0.2, 0.5, 0.9);
uniform vec3 hor_col : source_color = vec3(0.7, 0.85, 1.0);
uniform vec3 sun_col : source_color = vec3(1.0, 0.9, 0.7);
uniform float cover = 0.4;
uniform float stars = 0.0;      // weather: a sky full of them, a rainbow, a red moon, lost packets, lightning
uniform float bow = 0.0;
uniform float moon = 0.0;
uniform float glitch = 0.0;
uniform float gloom = 0.0;     // how much of the weather's colour the clouds take on
uniform float flash = 0.0;
varying vec3 dir;
void vertex() { dir = VERTEX; }
float fbm(vec2 p) { return vnoise(p) * 0.55 + vnoise(p * 2.1 + 7.0) * 0.28 + vnoise(p * 4.3 + 3.0) * 0.17; }
void fragment() {
	vec3 d = normalize(dir);
	if (glitch > 0.02) {
		float row = floor(d.y * 34.0), tk = floor(gt * 7.0), h = hash21(vec2(row, tk));
		float a = step(1.0 - glitch * 0.22, h) * (hash21(vec2(tk, row)) - 0.5) * 0.9; d.xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * d.xz;
	}
	float y = max(d.y, 0.0);
	vec3 c = mix(hor_col, top_col, pow(y, 0.48));
	float s = max(dot(d, sun_dir), 0.0);
	c += sun_col * (pow(s, 6.0) * 0.18 + pow(s, 60.0) * 0.35) * (1.0 - night);
	c = mix(c, sun_col * 1.35, smoothstep(0.9985, 0.9989, s));
	// moon
	float mo = dot(d, normalize(vec3(-sun_dir.x, abs(sun_dir.y) + 0.35, -sun_dir.z)));
	float md = smoothstep(0.9982, 0.9985, mo) * (1.0 - smoothstep(0.9984, 0.9988, dot(d, normalize(vec3(-sun_dir.x + 0.05, abs(sun_dir.y) + 0.38, -sun_dir.z)))) * 0.85);
	c = mix(c, vec3(0.95, 0.95, 1.0), md * night);
	// stars
	vec2 sp = d.xz / (0.35 + y) * 60.0; float st = hash21(floor(sp));
	vec2 sf = fract(sp) - 0.5;
	c += step(0.965, st) * smoothstep(0.12, 0.0, length(sf)) * max(night, stars) * (0.6 + 0.4 * sin(gt * 3.0 + st * 90.0)) * smoothstep(0.02, 0.25, y);
	// painterly clouds
	if (d.y > 0.02) {
		vec2 cp = d.xz / (d.y + 0.18) * 1.5 + gt * 0.006;
		float n = fbm(cp * 1.4);
		float cl = smoothstep(1.0 - cover, 1.0 - cover + 0.07, n) * smoothstep(0.02, 0.16, d.y);
		float lit = smoothstep(1.0 - cover, 1.0 - cover + 0.32, fbm(cp * 1.4 + sun_dir.xz * 0.18));
		vec3 cc = mix(mix(vec3(1.0), sun_col, 0.35), hor_col * 0.72, lit * 0.8) * mix(1.0, 0.16, night);
		cc = mix(cc, mix(top_col, hor_col, 0.35 + 0.5 * (1.0 - lit)) * 1.12, gloom);
		c = mix(c, cc, cl * 0.92);
	}
	if (bow > 0.01) {      // opposite the sun, two arcs, the second one backwards
		vec3 ax = normalize(vec3(-sun_dir.x, -0.12, -sun_dir.z)); float an = acos(clamp(dot(d, ax), -1.0, 1.0));
		float b1 = (an - 0.70) / 0.085, b2 = 1.0 - (an - 0.90) / 0.11;
		vec3 h1 = clamp(abs(mod((1.0 - b1) * 0.78 * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0), h2 = clamp(abs(mod((1.0 - b2) * 0.78 * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
		float m1 = smoothstep(0.0, 0.18, b1) * smoothstep(1.0, 0.82, b1), m2 = smoothstep(0.0, 0.18, b2) * smoothstep(1.0, 0.82, b2);
		float up = smoothstep(-0.02, 0.08, d.y) * bow; c = mix(c, h1, m1 * 0.62 * up); c = mix(c, h2, m2 * 0.3 * up);
	}
	if (moon > 0.01) {
		vec3 mc = normalize(vec3(-0.45, 0.42, -0.78)); float q = dot(d, mc), disc = smoothstep(0.9905, 0.9912, q), crater = vnoise(d.xy * 38.0) * 0.35;
		c += vec3(0.9, 0.12, 0.14) * pow(max(q, 0.0), 40.0) * 0.55 * moon; c = mix(c, vec3(1.0, 0.24, 0.22) * (1.05 - crater), disc * moon);
	}
	if (glitch > 0.02) { vec2 gp = floor(vec2(atan(d.x, d.z) * 14.0, d.y * 30.0)); float h = hash21(gp + floor(gt * 3.0)); c = mix(c, h > 0.985 ? vec3(1.0, 0.24, 0.6) : vec3(0.24, 0.85, 0.96), step(0.972, h) * glitch * 0.8); }
	c += vec3(0.55, 0.52, 0.8) * flash * (0.5 + 0.8 * (1.0 - y));
	ALBEDO = c;
}
