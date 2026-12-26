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
void vertex() { mat = COLOR.a; VERTEX = swayed(VERTEX, UV); lp = VERTEX; }
void fragment() {
	float e = step(mat, 0.1), gold = step(0.1, mat) * step(mat, 0.4), hair = step(0.4, mat) * step(mat, 0.6), skin = step(0.6, mat) * step(mat, 0.8);
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL; NORMAL = n;
	float f = clamp(dot(n, VIEW), 0.0, 1.0), rim = pow(1.0 - f, 3.0);
	vec3 c = COLOR.rgb * tint.rgb;
	c *= FRONT_FACING ? 1.0 : 0.82;
	// a band of light that runs around the hair, broken up by the locks
	float band = smoothstep(0.86, 0.97, f) * hair;
	c = mix(c, c * 1.25 + vec3(0.12, 0.05, 0.0), band);
	float ring = smoothstep(0.022, 0.006, abs(lp.y - 0.196 - 0.016 * (vnoise(vec2(lp.x * 95.0, lp.z * 60.0)) - 0.5))) * step(0.12, lp.y) * hair;
	c = mix(c, vec3(1.0, 0.66, 0.34), ring * 0.55);
	c = mix(c, c * 1.12 + vec3(0.14, 0.09, 0.02) * smoothstep(0.55, 0.9, f), gold);
	c = mix(c, glow_col.rgb, e);
	ALBEDO = mix(c, vec3(1.0), flash);
	vec3 warm = mix(vec3(1.0, 0.66, 0.40), vec3(1.0, 0.86, 0.66), skin);
	EMISSION = glow_col.rgb * e * 1.25 + aura.rgb * aura.a * (0.05 + rim * 0.9) + warm * rim * 0.20 + c * (0.05 + 0.26 * skin) + vec3(flash) * 0.7;
	EMISSION += c * mix(vec3(0.27, 0.26, 0.31), vec3(0.30, 0.24, 0.23), hair + skin) * (1.0 - e);      // the same soft light everywhere: at midnight and at dusk she is still in ivory
	EMISSION += c * dusk * hair * (0.45 + 0.55 * smoothstep(0.2, -0.9, lp.y));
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
