shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
#include "toon.gdshaderinc"
uniform vec3 sun_dir = vec3(0.4, 0.6, 0.3);
uniform vec3 top_col : source_color = vec3(0.2, 0.5, 0.9);
uniform vec3 hor_col : source_color = vec3(0.7, 0.85, 1.0);
uniform vec3 sun_col : source_color = vec3(1.0, 0.9, 0.7);
uniform float cover = 0.4;
varying vec3 dir;
void vertex() { dir = VERTEX; }
float fbm(vec2 p) { return vnoise(p) * 0.55 + vnoise(p * 2.1 + 7.0) * 0.28 + vnoise(p * 4.3 + 3.0) * 0.17; }
void fragment() {
	vec3 d = normalize(dir);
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
	c += step(0.965, st) * smoothstep(0.12, 0.0, length(sf)) * night * (0.6 + 0.4 * sin(gt * 3.0 + st * 90.0)) * smoothstep(0.02, 0.25, y);
	// painterly clouds
	if (d.y > 0.02) {
		vec2 cp = d.xz / (d.y + 0.18) * 1.5 + gt * 0.006;
		float n = fbm(cp * 1.4);
		float cl = smoothstep(1.0 - cover, 1.0 - cover + 0.07, n) * smoothstep(0.02, 0.16, d.y);
		float lit = smoothstep(1.0 - cover, 1.0 - cover + 0.32, fbm(cp * 1.4 + sun_dir.xz * 0.18));
		vec3 cc = mix(mix(vec3(1.0), sun_col, 0.35), hor_col * 0.72, lit * 0.8) * mix(1.0, 0.16, night);
		c = mix(c, cc, cl * 0.92);
	}
	ALBEDO = c;
}
