shader_type spatial;
render_mode specular_disabled;
#include "toon.gdshaderinc"
uniform float sight = 100.0;
varying vec3 coat;
varying float visibility;
void vertex() {
	vec3 centre = MODEL_MATRIX[3].xyz;
	float d = length(centre-cam_pos);
	visibility = 1.0-smoothstep(0.76*sight,sight,d);
	// Fade an animal between the lens and the player. Keep it solid in
	// front of the player so a close collision is still visible.
	vec3 ray = hero_pos+vec3(0.0,1.0,0.0)-cam_pos;
	float t = clamp(dot(centre+vec3(0.0,0.96,0.0)-cam_pos,ray)/max(dot(ray,ray),0.01),0.0,1.0);
	float cover = 1.0-smoothstep(0.49,1.62,length(centre+vec3(0.0,0.96,0.0)-cam_pos-t*ray));
	visibility *= 1.0-cover*(1.0-smoothstep(0.83,1.0,t));
	coat = COLOR.rgb;
}
void fragment() {
	if (visibility<1.0 && visibility<=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(0.06711,0.00584))))) discard;
	ALBEDO = coat*(0.94-0.16*wet);
	ROUGHNESS = 1.0;
}
void light() {
	DIFFUSE_LIGHT += toon_light(NORMAL,LIGHT,ATTENUATION,LIGHT_COLOR)*0.91;
}
