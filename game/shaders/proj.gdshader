shader_type spatial;
render_mode specular_disabled, fog_disabled;
#include "toon.gdshaderinc"
// vertex alpha: 0 = glowing in the instance colour, 1 = painted
// instance alpha: 2 = hostile, which gets a banded core here and a dark shell from proj_rim. Below 1 = a friend's, and that much of it is there:
// a fine grid of holes, so it stays opaque and needs no sorting
varying float g; varying vec3 ic; varying float foe; varying flat float there;
void vertex() { g = step(COLOR.a, 0.5); ic = INSTANCE_CUSTOM.rgb; foe = step(1.5, INSTANCE_CUSTOM.a); there = INSTANCE_CUSTOM.a; }
void fragment() {
	if (there < 0.995 && fract(52.982 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711, 0.00584)))) >= there) discard;
	float f = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = mix(COLOR.rgb, vec3(0.0), g);
	float core = mix(smoothstep(0.35, 0.95, f) * 0.75, step(0.72, f), foe);
	EMISSION = mix(vec3(0.0), mix(ic * mix(1.15, 0.8, foe), vec3(1.0), core), g);
	ROUGHNESS = 1.0;
}
void light() { DIFFUSE_LIGHT += toon_light(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR); }
