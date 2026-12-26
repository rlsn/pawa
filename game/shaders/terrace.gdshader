shader_type spatial;
render_mode specular_disabled, cull_disabled;
#include "toon.gdshaderinc"
// Vertex alpha: 0 light, 0.5 the mosaic floor, 1 stone.
uniform float lit = 0.0;                                  // how much the gold in the floor burns
uniform vec4 hue : source_color = vec4(1.0, 0.72, 0.30, 1.0);
uniform float dusk = 0.0;                                 // night over the lake: the marble turns blue
uniform vec3 beat = vec3(0.0, -99.0, 0.0);                // a wave through the floor from the middle: x how strong, y when
uniform float now = 0.0;
varying vec3 lp;
void vertex() { lp = VERTEX; }
float line(float d, float w) { float f = fwidth(d) + 1e-4; return 1.0 - smoothstep(w - f, w + f, abs(d)); }
void fragment() {
	float e = step(COLOR.a, 0.1), fl = step(0.1, COLOR.a) * step(COLOR.a, 0.7); vec3 n = FRONT_FACING ? NORMAL : -NORMAL; NORMAL = n;
	vec3 c = COLOR.rgb; float gold = 0.0, glow = e;
	float vein = vnoise(lp.xz * 0.35 + vnoise(lp.xz * 1.1 + lp.y) * 1.8); vein = 1.0 - smoothstep(0.0, 0.05, abs(vein - 0.5));
	c *= 1.0 - 0.10 * vein - 0.05 * vnoise(lp.xz * 2.7 + lp.y * 3.0);
	if (fl > 0.5) {
		float far = length(lp.xz), a = atan(lp.x, lp.z), q = a / 6.28318, r = far;      // the tiles are as large as tiles are, the ornament is as large as the place
		float ring = r / 4.6, id = floor(ring), seg = max(floor((id + 1.0) * 7.0), 7.0), cellx = q * seg + 0.5 * mod(id, 2.0);
		float h = hash21(vec2(floor(cellx), id)); c = mix(vec3(0.95, 0.92, 0.87), vec3(0.86, 0.80, 0.74), h * 0.8) * (1.0 - 0.10 * vein);
		float joint = max(line((fract(ring) - 0.5) * 4.6 - 2.3, 0.04) + line((fract(ring) - 0.5) * 4.6 + 2.3, 0.04), line((abs(fract(cellx) - 0.5) - 0.5) * 6.28318 * r / seg, 0.04)); c *= 1.0 - 0.22 * min(joint, 1.0);
		r = far / 2.1;
		// the sunburst in the middle, 16 petals and 16 more behind them
		float p1 = 13.4 * (0.56 + 0.44 * pow(abs(cos(a * 8.0)), 0.7)), p2 = 14.6 * (0.52 + 0.48 * pow(abs(sin(a * 8.0)), 0.7));
		c = mix(c, vec3(0.36, 0.29, 0.33), 1.0 - smoothstep(16.0, 16.05, r)); c = mix(c, vec3(0.83, 0.58, 0.44), 1.0 - smoothstep(p2 - 0.05, p2, r)); gold += line(r - p2, 0.10) * step(p1, r);
		c = mix(c, mix(vec3(0.95, 0.72, 0.52), vec3(0.98, 0.90, 0.78), smoothstep(4.0, 13.0, r)), 1.0 - smoothstep(p1 - 0.05, p1, r)); gold += line(r - p1, 0.12) + line(sin(a * 8.0) * r / 8.0, 0.05) * step(4.6, r) * step(r, p1 * 0.8);
		c = mix(c, vec3(0.44, 0.30, 0.26), 1.0 - smoothstep(4.0, 4.05, r)); gold += line(r - 4.0, 0.16) + line(r - 16.0, 0.16) + line(r - 17.2, 0.06);
		// two dark bands with rays, and twenty-four hours between them
		float b1 = step(30.0, r) * step(r, 33.0), b2 = step(50.0, r) * step(r, 54.0); c = mix(c, vec3(0.34, 0.28, 0.33), max(b1, b2));
		gold += line(r - 30.0, 0.09) + line(r - 33.0, 0.09) + line(r - 50.0, 0.11) + line(r - 54.0, 0.11);
		float z1 = abs(fract(q * 96.0) - 0.5) * 2.0, z2 = abs(fract(q * 72.0) - 0.5) * 2.0;
		gold += b1 * line((r - 30.4 - z1 * 2.2), 0.09) + b2 * step(r - 50.4, (1.0 - z2) * 3.0) * step(50.4, r);
		float hr = abs(fract(q * 24.0) - 0.5) * 6.28318 * r / 24.0; gold += (1.0 - smoothstep(0.10, 0.14, hr)) * step(36.0, r) * step(r, 47.0) * step(0.5, 1.0 - 0.6 * step(0.5, fract(floor(q * 24.0) * 0.5)) * step(41.0, r));
		gold += line(r - 36.0 - 5.5 * (0.5 + 0.5 * cos(a * 24.0)), 0.07) * step(35.0, r);
		gold = min(gold, 1.0);
		float wave = beat.x * exp(-abs(r - (now - beat.y) * 26.0) * 0.45) * exp(-(now - beat.y) * 0.7);
		c = mix(c, vec3(0.93, 0.70, 0.34), gold); glow = gold * (lit * (0.75 + 0.25 * sin(now * 2.6 - r * 0.35)) + wave * 2.0); c += hue.rgb * wave * 0.25;
	}
	c *= 0.80; c = mix(c, c * vec3(0.42, 0.46, 0.78), dusk * 0.8 * (1.0 - glow * 0.5));
	ALBEDO = mix(c, hue.rgb, clamp(glow, 0.0, 1.0) * 0.6); EMISSION = hue.rgb * glow * 1.15; ROUGHNESS = 1.0;
}
void light() { DIFFUSE_LIGHT += toon_light(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR); }
