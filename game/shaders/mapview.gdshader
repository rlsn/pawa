shader_type canvas_item;
#include "toon.gdshaderinc"
#include "springs.gdshaderinc"
#define ZEN_MAP
#include "zen.gdshaderinc"
uniform bool classic;
uniform sampler2D baked : source_color, filter_linear, repeat_disable;
// Draws the picture of a random map for the map page and the radar, once. The classic one is a file, made by tools/bake_world.gd.
uniform sampler2D ground : filter_linear, repeat_disable;
uniform sampler2D high : filter_nearest, repeat_disable;
uniform sampler2D walls : filter_nearest, repeat_disable;
uniform sampler2D geology : filter_linear_mipmap, repeat_disable;
#include "sector_field.gdshaderinc"
float h(vec2 uv) {
	vec2 cells = vec2(textureSize(high,0)-ivec2(1));
	vec2 p = clamp(uv*cells,vec2(0.0),cells-0.001);
	ivec2 i = ivec2(p); vec2 f = fract(p);
	return mix(mix(texelFetch(high, i, 0).r, texelFetch(high, i + ivec2(1, 0), 0).r, f.x), mix(texelFetch(high, i + ivec2(0, 1), 0).r, texelFetch(high, i + ivec2(1, 1), 0).r, f.x), f.y);
}
void fragment() {
	float y = h(UV); vec4 g = texture(ground, UV); vec3 c = g.rgb;
	float shade = clamp(1.0 + (h(UV - 4.0/2560.0) - y) * -0.06, 0.5, 1.4);
	if (y < 0.0) { c = mix(vec3(0.184, 0.471, 0.722), vec3(0.110, 0.310, 0.541), clamp(-y / 20.0, 0.0, 1.0)); shade = 1.0; }
	else if (g.a * 24.0 < 5.0) c = vec3(0.290, 0.302, 0.341);
	if (texture(walls, UV).r > 0.001) c = vec3(0.133, 0.141, 0.173);
	vec3 page = classic ? texture(baked,UV).rgb : c*shade;
	vec2 pos = UV * 2560.0 - 1280.0;
	vec4 weights = surface_weights(pos);
	vec4 route = highway_mask(pos);
	if (route.r>0.0 && y>0.0) {
		float exposure = max(smoothstep(13.0,41.0,y),route.b*0.73);
		vec3 clay = mix(vec3(0.838,0.478,0.281),vec3(0.441,0.187,0.123),exposure)*shade;
		clay = mix(clay,vec3(0.97,0.72,0.449),smoothstep(0.15,0.72,route.g));
		if (g.a*24.0<5.0) clay = vec3(0.226,0.181,0.210);
		if (texture(walls,UV).r>0.001) clay *= vec3(0.52,0.37,0.46);
		page = mix(page,clay,route.r);
	}
	float zen;
	vec4 path = spring_field(pos,weights.rgb,zen);
	if (zen>0.0 && y>0.0 && g.a*24.0>5.0 && texture(walls,UV).r<0.001) {
		vec3 banks = zen_banks(pos,y);
		page = mix(page,zen_turf(banks)*shade*1.18,zen*0.88);
	} else if (zen>0.0 && y< -0.01 && y> -0.31) {
		page = mix(page,vec3(0.134,0.357,0.413),zen*0.80);
	}
	if (weights.a>0.0 && y>0.0 && texture(walls,UV).r<0.001) {
		float spur = local_field(waste_field,pos-waste_origin).r;
		vec3 ochre = mix(vec3(0.55,0.226,0.134),vec3(0.26,0.095,0.086),smoothstep(10.0,28.0,y))*shade;
		float lane = max(1.0-smoothstep(4.0,6.0,g.a*24.0),smoothstep(0.18,0.62,spur));
		page = mix(page,mix(ochre,vec3(0.99,0.685,0.39),lane),weights.a);
	}
	if (y > 0.0 && g.a*24.0 > 5.0) page = mix(page,vec3(0.85,0.72,0.48),smoothstep(0.22,0.68,path.g)*path.r);
	vec3 seep = sector_field(pos);
	if (seep.x>0.0 && y> -3.0) {
		vec3 marsh = mix(vec3(0.404,0.487,0.176),vec3(0.711,0.739,0.224),seep.z)*shade;
		if (y<0.0) marsh = vec3(0.175,0.346,0.235);
		if (g.a*24.0<5.0) marsh = vec3(0.785,0.755,0.699);
		if (texture(walls,UV).r>0.001) marsh = vec3(0.207,0.229,0.151);
		page = mix(page,marsh,seep.x*smoothstep(-3.0,-0.3,y));
	}
	COLOR = vec4(page,1.0);
}
