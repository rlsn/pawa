shader_type spatial;
render_mode specular_disabled;
#include "toon.gdshaderinc"
// What LADY CLAUDE throws around: actor.gdshader, but close to the camera it dissolves, or a bus in your face would be all there is to see.
// vertex alpha 0 = emissive panel
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 glow_col : source_color = vec4(1.0, 0.4, 0.4, 1.0);
uniform vec4 aura : source_color = vec4(0.0);
uniform float flash = 0.0;
uniform float dissolve = 0.0;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float near = smoothstep(4.0, 11.0, -VERTEX.z); if (fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) > near * 0.92 + 0.08) discard;
	float e = step(COLOR.a, 0.02);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 c = mix(COLOR.rgb * tint.rgb, glow_col.rgb, e);
	ALBEDO = mix(c, vec3(1.0), flash);
	EMISSION = glow_col.rgb * e * 1.3 + aura.rgb * aura.a * (0.25 + rim * 1.6) + rim * 0.10 + vec3(flash) * 0.8;
	if (dissolve > 0.0) { float n = vnoise(lp.xy * 7.0 + lp.z * 5.0); if (n < dissolve) discard; EMISSION += glow_col.rgb * step(n, dissolve + 0.08) * 2.0; }
	ROUGHNESS = 1.0;
}
void light() { DIFFUSE_LIGHT += toon_light(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR); }
