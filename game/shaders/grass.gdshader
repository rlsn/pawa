shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;
#include "toon.gdshaderinc"
#include "height.gdshaderinc"
// One draw call of tufts that wraps around the camera. All placement happens here.
uniform float span = 96.0;
uniform vec3 pit = vec3(0.0);
varying vec3 vc; varying float up;
void vertex() {
	vec2 cell = INSTANCE_CUSTOM.xy * span;
	vec2 c = cam_pos.xz;
	vec2 w = c + mod(cell - c, span) - span * 0.5;
	float dist = distance(w, c);
	vec4 m = mapsample(w);
	float h = hsample(w);
	float slope = abs(hsample(w + vec2(2, 0)) - h) + abs(hsample(w + vec2(0, 2)) - h);
	float green = smoothstep(0.05, 0.14, m.g - max(m.r * 0.92, m.b));
	float dry = smoothstep(0.3, 0.4, m.r - m.b) * 0.35 * step(0.7, INSTANCE_CUSTOM.z);
	dry *= 1.0 - step(0.8, m.r) * step(m.g, 0.55);      // nothing grows on lava
	float s = max(green, dry) * step(6.5, m.a * 24.0) * step(1.6, h) * smoothstep(2.6, 1.6, slope);
	s *= smoothstep(span * 0.5, span * 0.36, dist) * (0.55 + INSTANCE_CUSTOM.z * 0.75) * step(0.3, vnoise(w * 0.12) + INSTANCE_CUSTOM.w * 0.35);
	s *= smoothstep(1.2, 5.0, length(vec3(w.x, h, w.y) - cam_pos)) * 0.82;
	s *= step(pit.z + 9.0, distance(w, pit.xy));
	s *= 1.0 - step(length(w), 127.0) * step(abs(h - 2.4), 0.02);      // nor on marble, see world/terrace.gd
	float a = INSTANCE_CUSTOM.w * 6.283;
	vec3 v = VERTEX * s;
	v.xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * v.xz;
	up = UV.y;
	float wind = sin(gt * 2.0 + w.x * 0.21 + w.y * 0.17) * 0.16 + sin(gt * 4.3 + w.x) * 0.05;
	v.x += wind * up * up * s; 
	vec2 away = w - hero_pos.xz; float hd = length(away);
	float push = smoothstep(1.7, 0.3, hd) * step(abs(hero_pos.y - h), 2.0);
	v.xz += normalize(away + 0.001) * push * 0.7 * up; v.y *= 1.0 - push * 0.55;
	VERTEX = vec3(w.x, h, w.y) + v;
	NORMAL = vec3(0.0, 1.0, 0.0);
	vc = m.rgb * mix(0.66, 1.0 + INSTANCE_CUSTOM.z * 0.16, up);
}
void fragment() { ALBEDO = vc * (1.0 - wet * 0.25); NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); ROUGHNESS = 1.0; }
void light() { DIFFUSE_LIGHT += toon_light(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR); }
