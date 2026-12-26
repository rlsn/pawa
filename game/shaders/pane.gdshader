shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "toon.gdshaderinc"
// A train window: drops run back along it in the rain, frost creeps in from the edges in the snow
uniform float rain = 0.0;
uniform float frost = 0.0;
uniform float speed = 1.0;      // 0 standing .. 1 full speed: how flat the drops run
uniform vec4 drop : source_color = vec4(0.75, 0.87, 1.0, 0.6);
void fragment() {
	vec2 p = vec2(UV.x * 1.85, (1.0 - UV.y) * 1.35);
	float a = 0.05 * step(0.5, fract((p.x + p.y * 0.6) * 0.55)) , s = 0.0;
	vec2 run = normalize(vec2(-0.25 - speed * 1.6, -1.0));
	for (int k = 0; k < 2; k++) {
		vec2 q = vec2(dot(p, vec2(-run.y, run.x)), dot(p, run)) * (k == 0 ? 1.0 : 1.7) + float(k) * 3.7;
		float row = floor(q.x * 13.0), h = hash21(vec2(row, float(k) + 5.0));
		float along = fract(q.y * 0.9 - gt * (0.5 + h * 0.7 + speed) + h * 9.0), across = abs(fract(q.x * 13.0) - 0.5);
		s = max(s, step(1.0 - rain * 0.75, hash21(vec2(row, float(k) + 11.0))) * smoothstep(0.55, 1.0, along) * smoothstep(0.16, 0.05, across));
	}
	vec2 e = min(UV, 1.0 - UV) * vec2(1.85, 1.35);
	float ice = frost * smoothstep(0.34, 0.0, min(e.x, e.y) + (vnoise(p * 9.0) - 0.5) * 0.24);
	ALBEDO = mix(mix(vec3(1.0), drop.rgb, step(0.01, s)), vec3(0.93, 0.98, 1.0), ice);
	ALPHA = clamp(max(max(a, s * drop.a), ice * 0.85), 0.0, 1.0);
}
