shader_type spatial;
render_mode specular_disabled, cull_disabled, depth_draw_always;
#include "toon.gdshaderinc"
#include "height.gdshaderinc"
#include "springs.gdshaderinc"
varying vec3 wp;
uniform vec4 spell = vec4(0.0);              // somebody else's sky in it, see world/terrace.gd: its colour, and how much
uniform vec3 pit = vec3(0.0, 0.0, -1.0);      // x, z, radius of the way down: no sea in there
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += (sin(wp.x * 0.09 + gt * 0.9) + cos(wp.z * 0.11 + gt * 0.7)) * 0.12;
}
float web(vec2 p) {
	vec2 i = floor(p), f = fract(p); float d1 = 9.0, d2 = 9.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y)); float h = hash21(i + g);
		vec2 o = 0.5 + 0.42 * sin(gt * 0.6 + 6.28 * vec2(h, fract(h * 13.7)));
		float d = length(g + o - f); if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) d2 = d;
	}
	return smoothstep(0.09, 0.02, d2 - d1);
}
void fragment() {
	if (distance(wp.xz, pit.xy) < pit.z) discard;
	bool inside = max(abs(wp.x), abs(wp.z)) < 1020.0;
	float depth = inside ? -hsample(wp.xz) : 26.0;
	vec3 bed = inside ? mapsample(wp.xz).rgb : vec3(0.1, 0.3, 0.4);
	float tox = inside ? smoothstep(0.02, -0.06, bed.b - 0.45 * bed.g) : 0.0;
	vec3 shallow = mix(vec3(0.20, 0.72, 0.74), vec3(0.45, 0.72, 0.10), tox);
	vec3 deep = mix(vec3(0.03, 0.22, 0.47), vec3(0.16, 0.30, 0.03), tox);
	float t = clamp(depth / 9.0, 0.0, 1.0);
	vec3 col = mix(shallow, deep, sqrt(t));
	float dist = length(wp - cam_pos);
	float w = dist < 220.0 ? web(wp.xz * 0.16 + sin(gt * 0.2)) * (1.0 - smoothstep(120.0, 220.0, dist)) : 0.0;
	float lake = spring_field(wp.xz).r;
	vec3 lagoon = mix(vec3(0.30,0.68,0.65),vec3(0.12,0.43,0.54),sqrt(t));
	col = mix(col,lagoon,lake);
	col = mix(col, vec3(0.8, 1.0, 1.0), w * mix(0.28,0.075,lake));
	if (spell.a > 0.001) {
		vec2 g = wp.xz * 0.9 + vec2(gt * 0.5, gt * 0.3); float gl = pow(vnoise(g) * vnoise(g * 1.7 - gt * 0.6), 3.0) * 7.0 * (1.0 - smoothstep(60.0, 420.0, dist));
		col = mix(col, spell.rgb * mix(0.55, 1.05, smoothstep(20.0, 320.0, dist)) + vec3(1.0, 0.75, 0.42) * (gl + w * 0.18), spell.a * 0.85);
	}
	float foam = step(depth, 0.42 + 0.28 * sin(gt * 1.3 + vnoise(wp.xz * 0.35) * 7.0));
	col = mix(col, vec3(0.95, 1.0, 1.0), foam * 0.8);
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(col, vec3(0.62, 0.80, 0.95), fr * 0.45 * (1.0 - night));
	EMISSION = col * (0.06 + tox * 0.35);
	ALPHA = clamp(0.55 + t * 0.6 + foam + fr * 0.4, 0.0, 0.96);
	ROUGHNESS = 1.0;
}
void light() { DIFFUSE_LIGHT += (0.35 + 0.65 * smoothstep(0.0, 0.4, dot(NORMAL, LIGHT))) * (0.4 + 0.6 * ATTENUATION) * LIGHT_COLOR * 0.3183; }
