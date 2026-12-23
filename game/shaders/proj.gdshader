shader_type spatial;
render_mode specular_disabled, fog_disabled;
#include "toon.gdshaderinc"
// vertex alpha: 0 = glowing in the instance colour, 1 = painted
varying float g; varying vec3 ic;
void vertex() { g = step(COLOR.a, 0.5); ic = INSTANCE_CUSTOM.rgb; }
void fragment() {
	float f = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = mix(COLOR.rgb, vec3(0.0), g);
	EMISSION = mix(vec3(0.0), mix(ic * 1.15, vec3(1.0), smoothstep(0.35, 0.95, f) * 0.75), g);
	ROUGHNESS = 1.0;
}
void light() { DIFFUSE_LIGHT += toon_light(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR); }
