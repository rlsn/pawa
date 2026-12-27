shader_type spatial;
render_mode specular_disabled;
#include "toon.gdshaderinc"
#include "height.gdshaderinc"
uniform sampler2D mineral : filter_linear_mipmap, repeat_enable;
varying vec3 stone_pos;
varying vec3 axis;
void vertex() {
	stone_pos = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	axis = abs((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz);
}
void fragment() {
	vec3 p = stone_pos;
	vec2 uv = axis.y > 0.7 ? p.xz : (axis.x > axis.z ? p.zy : p.xy);
	vec4 wear = texture(mineral,uv*0.073)-0.5;
	float dust = 1.0-smoothstep(-0.13,1.45,p.y-hsample(p.xz)+0.63*wear.a);
	float fired = smoothstep(0.03,0.23,COLOR.r-COLOR.b);
	vec3 stone = mix(COLOR.rgb,COLOR.rgb*vec3(0.78,0.70,0.65),dust);
	stone *= 1.0+fired*(0.22*wear.b+0.17*wear.g+0.15*wear.a);
	ALBEDO = stone*(1.0-0.18*wet);
	EMISSION = COLOR.rgb*(1.0-step(0.02,COLOR.a))*(0.32+1.15*night);
	ROUGHNESS = 1.0;
}
void light() { DIFFUSE_LIGHT += toon_light(NORMAL,LIGHT,ATTENUATION,LIGHT_COLOR); }
