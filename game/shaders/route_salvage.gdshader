shader_type spatial;
render_mode specular_disabled;
#include "toon.gdshaderinc"
uniform sampler2D patina : filter_linear_mipmap, repeat_enable;
varying vec3 local_pos;
varying vec3 plane;
void vertex() {
	local_pos = VERTEX;
	plane = abs(NORMAL);
}
void fragment() {
	vec2 uv = plane.x>0.71 ? local_pos.zy : plane.y>0.71 ? local_pos.xz : local_pos.xy;
	vec4 scar = texture(patina,uv*vec2(0.175,0.39))-0.5;
	float streak = vnoise(uv*vec2(4.6,32.0)+0.28*scar.ab);
	float oxide = vnoise(uv*vec2(18.0,12.0)+streak*0.43);
	float chip = smoothstep(0.655,0.84,oxide+0.52*scar.g-0.13*streak);
	float dust = 1.0-smoothstep(0.1,0.92,local_pos.y+scar.g+0.08*streak);
	vec3 paint = mix(COLOR.rgb,vec3(0.31,0.139,0.076),chip*0.7);
	paint *= (0.717+0.13*streak+0.45*scar.g+0.55*scar.b)*(1.0-0.22*dust);
	ALBEDO = mix(paint,vec3(0.25,0.12,0.082),dust*0.32)*(1.0-0.15*wet);
	ROUGHNESS = 0.91;
}
void light() {
	float lambert = max(0.0,dot(NORMAL,LIGHT));
	DIFFUSE_LIGHT += (0.07+0.85*lambert*ATTENUATION)*LIGHT_COLOR*0.3183;
}
