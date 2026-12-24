shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "toon.gdshaderinc"
// Three flat things. mode 0: the bed of clouds, 1: the surface of the sea from below, 2: a whirlpool, drawn on a disc
uniform int mode = 0;
uniform vec3 a : source_color; uniform vec3 b : source_color;
varying vec3 wp;
float puffs(vec2 p) { return vnoise(p) * 0.55 + vnoise(p * 2.3 + 7.0) * 0.3 + vnoise(p * 5.1) * 0.15; }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; if (mode == 0) { float h = puffs(wp.xz * 0.045 + gt * 0.02); VERTEX.y += h * 9.0 - 5.5; wp.y += h * 9.0 - 5.5; } }
void fragment() {
	if (mode == 0) { float h = puffs(wp.xz * 0.045 + gt * 0.02); float s = smoothstep(0.25, 0.7, h); ALBEDO = mix(a, b, floor(s * 4.0 + 0.5) / 4.0); }
	else if (mode == 1) { float w = vnoise(wp.xz * 0.12 + gt * 0.25) * vnoise(wp.xz * 0.15 - gt * 0.2); ALBEDO = mix(a, b, smoothstep(0.25, 0.45, w)); ALPHA = 0.85; }
	else {
		vec2 q = UV * 2.0 - 1.0; float d = length(q), an = atan(q.y, q.x); float arm = 0.5 + 0.5 * sin(an * 3.0 + 9.0 / (d + 0.22) + gt * 3.2);
		float foam = smoothstep(0.62, 0.9, arm) * smoothstep(1.0, 0.7, d); ALBEDO = mix(mix(vec3(0.0, 0.03, 0.09), a, smoothstep(0.0, 0.75, d)), b, foam * smoothstep(0.08, 0.3, d)); ALPHA = smoothstep(1.0, 0.72, d) * 0.95;
	}
}
