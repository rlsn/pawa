shader_type spatial;
render_mode specular_disabled, cull_disabled, ambient_light_disabled;
#include "lady.gdshaderinc"
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 glow_col : source_color = vec4(1.0, 0.72, 0.34, 1.0);
uniform vec4 aura : source_color = vec4(0.0);
uniform float flash = 0.0;
uniform float dissolve = 0.0;      // she comes and goes as embers, from the hem upwards
uniform float dusk = 0.0;          // 1: the last phase, when the hair itself is lit
varying vec3 lp; varying float mat;
varying flat float drawn;       // the same, but not blended: a feather fades from light to cloth, and on the way there it is no face
void vertex() { mat = COLOR.a; drawn = mat; VERTEX = swayed(VERTEX, UV, mat); lp = VERTEX; }

// Flat amber, dark pupil and a single white glint, clipped to the eye mesh.
vec3 amber(vec2 p) {
	float aa = max(0.004, 0.5 * length(fwidth(p)));
	float r = length(p);
	vec3 c = mix(vec3(1.0, 0.64, 0.19), vec3(0.63, 0.22, 0.08), smoothstep(-0.83, 0.28, p.y));
	c = mix(c, vec3(0.22, 0.08, 0.09), smoothstep(0.89 - aa, 0.89 + aa, r));
	c = mix(c, vec3(1.0, 0.99, 0.96), smoothstep(1.0 - aa, 1.0 + aa, r));
	c = mix(vec3(0.18, 0.07, 0.10), c, smoothstep(0.44 - aa, 0.44 + aa, length(p - vec2(0.0, 0.19))));
	return mix(vec3(1.0), c, smoothstep(0.19 - aa, 0.19 + aa, length(p - vec2(0.47, 0.26))));
}
void fragment() {
	float e = step(mat, 0.1), gold = step(0.1, mat) * step(mat, 0.4), hair = step(0.4, mat) * step(mat, 0.6), skin = step(0.6, mat) * step(mat, 0.8);
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL; NORMAL = n;
	float f = clamp(dot(n, VIEW), 0.0, 1.0), rim = pow(1.0 - f, 3.0) * (1.0 - 0.68 * hair);
	vec3 c = COLOR.rgb * tint.rgb;
	c *= FRONT_FACING ? 1.0 : 0.82;
	// Two broad tones on the copper locks.
	c *= 1.0 + hair * (0.13 * smoothstep(0.84, 0.88, f) - 0.04);
	float glint = 1.0 - smoothstep(0.012, 0.020, abs(lp.y - 0.213 + 0.23 * lp.x * lp.x));
	c += vec3(0.15, 0.12, 0.06) * hair * glint * smoothstep(0.80, 0.87, f);
	c = mix(c, c * 1.12 + vec3(0.14, 0.09, 0.02) * smoothstep(0.55, 0.9, f), gold);
	c = mix(c, glow_col.rgb, e);
	ALBEDO = mix(c, vec3(1.0), flash);
	vec3 warm = mix(vec3(1.0, 0.66, 0.40), vec3(1.0, 0.86, 0.66), skin);
	EMISSION = glow_col.rgb * e * 1.25 + aura.rgb * aura.a * (0.05 + rim * 0.9) + warm * rim * 0.20 + c * (0.05 + 0.26 * skin) + vec3(flash) * 0.7;
	EMISSION += c * mix(vec3(0.27, 0.26, 0.31), vec3(0.30, 0.24, 0.23), hair + skin) * (1.0 - e);      // the same soft light everywhere: at midnight and at dusk she is still in ivory
	EMISSION += c * dusk * hair * (0.45 + 0.55 * smoothstep(0.2, -0.9, lp.y));
	// Keep the graphic face readable through all three lighting changes.
	if (drawn > 0.72 && drawn < 0.76) {
		ALBEDO *= 0.16;
		EMISSION = c * vec3(0.95, 0.93, 0.93) + vec3(flash);
	} else if (drawn > 0.875 && drawn < 0.94) {
		ALBEDO = vec3(0.0);
		EMISSION = (drawn > 0.905 ? amber(UV) : COLOR.rgb) * tint.rgb + vec3(flash);
	}
	if (dissolve > 0.0) {
		float q = vnoise(lp.xy * 26.0 + lp.z * 19.0) * 0.45 + clamp((lp.y + 0.4) / 2.4, 0.0, 1.0) * 0.55;
		if (q < dissolve) discard;
		EMISSION += vec3(1.0, 0.55, 0.18) * step(q, dissolve + 0.045) * 3.0;
	}
	ROUGHNESS = 1.0;
}
void light() {
	vec3 shade = mat > 0.8 ? vec3(0.36, 0.34, 0.45) : mat > 0.6 ? vec3(0.42, 0.24, 0.22) : vec3(0.30, 0.14, 0.13), sun = mix(vec3(dot(LIGHT_COLOR, vec3(0.3, 0.5, 0.2))), LIGHT_COLOR, 0.22);
	 float nl = dot(NORMAL, LIGHT); float b = smoothstep(-0.06, 0.10, nl) * 0.66 + smoothstep(0.30, 0.55, nl) * 0.34; DIFFUSE_LIGHT += mix(shade, vec3(1.0), b) * mix(0.55, 1.0, ATTENUATION) * min(sun, vec3(3.6)) * 0.3183 * 0.80; }
