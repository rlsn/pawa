shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "toon.gdshaderinc"
// See combat/barrage.gd. Of an instance: x axis = which way, y axis = when, how long, how much it turns, z axis = size, look, dice. Custom = speed, push, start, factor.
uniform float now = 0.0;
uniform float wiped = -100.0;
varying flat vec3 col; varying flat float look; varying float left; varying float born; varying float burst; varying flat float dice; varying float clear;
void vertex() {
	vec3 dir = MODEL_MATRIX[0].xyz, ti = MODEL_MATRIX[1].xyz, sz = MODEL_MATRIX[2].xyz, o = MODEL_MATRIX[3].xyz; vec4 m = INSTANCE_CUSTOM;
	float t = now - ti.x, dead = step(ti.x, wiped); burst = dead * clamp((now - wiped) / 0.7, 0.0, 1.0);
	float u = mix(t, wiped - ti.x, dead);
	float turn = ti.z * (1.0 - exp(-0.9 * u)), cs = cos(turn), sn = sin(turn);
	dir = vec3(dir.x * cs + dir.z * sn, dir.y, -dir.x * sn + dir.z * cs);
	vec3 p = o + dir * (m.z + m.x * u + 0.5 * m.y * u * u) * m.w;
	p += (normalize(vec3(sin(sz.z * 9.1 + o.x), 0.9, cos(sz.z * 7.3 + dir.x * 40.0))) * 3.0 + vec3(0.0, -2.0 * burst, 0.0)) * burst;
	float on = step(0.0, u) * step(u, ti.y) * step(burst, 0.999);
	born = smoothstep(0.0, 0.16, u); left = smoothstep(0.0, 0.22, ti.y - u);
	float s = sz.x * mix(2.4, 1.0, born) * left * (1.0 - burst) * on;
	look = sz.y; col = COLOR.rgb; dice = sz.z;
	vec3 vp = (VIEW_MATRIX * vec4(p, 1.0)).xyz; vec2 q = VERTEX.xy;
	clear = mix(0.08, 1.0, smoothstep(3.2, 7.0, -vp.z));      // what is between you and yourself must not hide you
	vec3 vd = (VIEW_MATRIX * vec4(dir * sign(m.x + m.y * u + 0.001), 0.0)).xyz; vec2 along = vd.xy + vec2(0.0001, 0.0002); float slim = clamp(length(along) * 1.4, 0.0, 1.0); along = normalize(along);
	float spin = look > 2.5 ? now * 2.2 + sz.z : 0.0;
	if (look > 0.5 && look < 2.5) q = along * q.y * mix(0.75, 1.0, slim) + vec2(along.y, -along.x) * q.x;
	else q = vec2(q.x * cos(spin) - q.y * sin(spin), q.x * sin(spin) + q.y * cos(spin));
	VERTEX = vp + vec3(q * s * 1.55, 0.0); NORMAL = vec3(0.0, 0.0, 1.0); UV = (UV - 0.5) * 3.1;
}
void fragment() {
	vec2 p = UV; float r = length(p), d;      // d < 0 inside, in shares of its size
	if (look < 0.5) d = r - 0.86;
	else if (look < 1.5) { vec2 q = vec2(p.x * 2.15, p.y); d = (length(q) - 1.12 + 0.30 * abs(q.y)) * 0.62; }
	else if (look < 2.5) { vec2 q = abs(p) - vec2(0.56, 0.82); d = max(q.x, q.y); }
	else if (look < 3.5) { float a = atan(p.y, p.x); d = r - 0.62 - 0.36 * pow(0.5 + 0.5 * cos(a * 8.0), 1.6); }
	else { float a = atan(p.y, p.x); d = r - 0.94 - 0.05 * sin(a * 12.0 + now * 5.0); }
	float w = max(fwidth(r), 0.01), body = 1.0 - smoothstep(-w, w, d), core = 1.0 - smoothstep(-0.30 - w, -0.30 + w * 2.0, d), dark = body * (1.0 - smoothstep(-0.13 - w, -0.13, d));
	float line = look > 1.5 && look < 2.5 ? step(0.5, fract(p.y * 3.4)) * step(abs(p.x), 0.38) * step(abs(p.y), 0.66) : 0.0;
	vec3 c = mix(col, vec3(1.0, 0.985, 0.94), core); c = mix(c, col * 0.9, line * 0.75);
	c = mix(c, col * 0.34 + vec3(0.05, 0.0, 0.03), smoothstep(-0.10, -0.02, d) * 0.85);
	float halo = exp(-max(d, 0.0) * 5.2) * 0.42 * (1.0 - smoothstep(1.2, 1.52, r));
	ALBEDO = mix(col * 1.15, c * (look > 3.5 ? 1.1 : 1.0), body);
	ALPHA = max(body, halo) * (0.35 + 0.65 * born) * (1.0 - burst * 0.4) * clear;
	if (ALPHA < 0.01) discard;
}
