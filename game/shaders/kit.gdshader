shader_type spatial;
render_mode specular_disabled;
#include "toon.gdshaderinc"
varying vec3 lp; varying vec3 ln; varying flat vec4 cu; varying flat vec3 sc; varying vec4 tint;
void vertex() {
	sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	lp = VERTEX * sc; ln = NORMAL; cu = INSTANCE_CUSTOM; tint = COLOR;
}
void fragment() {
	vec3 col = tint.rgb;
	int kind = int(cu.x + 0.5);
	vec3 em = vec3(0.0);
	vec2 uv = abs(ln.x) > 0.6 ? vec2(lp.z, lp.y) : vec2(lp.x, lp.y);
	vec2 uw = fwidth(uv);
	float side = step(abs(ln.y), 0.5); vec2 face = floor(ln.xz + 0.5);      // whole numbers: the hash below blows up the tiny differences between pixels
	if (kind == 1) {
		vec2 cs = vec2(2.6, 3.4);
		float bot = uv.y + sc.y * 0.5;
		vec2 g = vec2(uv.x / cs.x + 0.5, bot / cs.y);
		vec2 id = floor(g), f = fract(g);
		float hw = abs(ln.x) > 0.6 ? sc.z * 0.5 : sc.x * 0.5;
		float edge = step(abs((id.x) * cs.x) + 1.1, hw) * step((id.y + 0.9) * cs.y, sc.y);
		// far away a window is smaller than a pixel: settle on the wall's average instead of twinkling
		vec2 px = uw / cs; float far = smoothstep(0.3, 0.9, max(px.x, px.y)); vec2 a = px * 0.5 + 1e-4;
		float win = smoothstep(0.18 - a.x, 0.18 + a.x, f.x) * (1.0 - smoothstep(0.82 - a.x, 0.82 + a.x, f.x)) * smoothstep(0.24 - a.y, 0.24 + a.y, f.y) * (1.0 - smoothstep(0.80 - a.y, 0.80 + a.y, f.y));
		win = mix(win, 0.36, far) * side * edge;
		float h = hash21(id + cu.y * 97.0 + face * 13.0);
		float on = mix(step(h, cu.z), cu.z, far);
		vec3 warm = mix(vec3(1.0, 0.78, 0.42), vec3(0.62, 0.85, 1.0), mix(step(0.75, fract(h * 17.0)), 0.25, far));
		vec3 glass = mix(vec3(0.13, 0.20, 0.30), vec3(0.45, 0.66, 0.85), mix(f.y * 0.5 + 0.35 * fract(h * 7.0), 0.43, far)) * (1.0 - night * 0.75);
		col = mix(col * (0.93 + 0.07 * mix(step(0.92, f.y), 0.08, far)), glass, win);
		em = warm * win * on * night * 1.25;
		col *= mix(0.72, 1.0, clamp(bot / 9.0, 0.0, 1.0));
	} else if (kind == 2) {
		em = col * mix(0.35, 1.0, cu.z) * (0.55 + 0.75 * night) * (0.93 + 0.07 * sin(gt * 9.0 + cu.y * 40.0));
		col *= 0.6;
	} else if (kind == 3) {
		float s = stripes(sc.y > 3.0 || sc.y < 1.0 ? (sc.y > 8.0 ? lp.y * 0.18 : uv.x * 0.5) : uv.x * 1.2);
		col = mix(col, sc.y < 1.0 || sc.y > 8.0 ? vec3(0.95) : col * 0.72, s * 0.9);
	} else if (kind == 4) {
		// stocked shelves
		vec2 g = vec2(uv.x * 2.4, (uv.y + sc.y * 0.5) * 1.6); float h = hash21(floor(g) + cu.y * 31.0);
		vec3 item = 0.5 + 0.5 * cos(vec3(0.0, 2.1, 4.2) + h * 6.28);
		col = mix(vec3(0.35, 0.36, 0.4), item, step(0.15, fract(g.x)) * step(fract(g.y), 0.2 + 0.6 * h));
		em = col * 0.35;
	}
	col = mix(col, col * 0.75, wet * 0.8);
	ALBEDO = col; EMISSION = em; ROUGHNESS = 1.0;
}
void light() { DIFFUSE_LIGHT += toon_light(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR); }
