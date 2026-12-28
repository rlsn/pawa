shader_type canvas_item;
// Second layer: the colours of Route 99, Mindful Meadows and the Shattered Badlands.
#include "toon.gdshaderinc"
#define WITHOUT_TRAILS
#include "springs.gdshaderinc"
#define ZEN_MAP
#include "zen.gdshaderinc"
#include "mapview.gdshaderinc"
uniform sampler2D walls : filter_nearest, repeat_disable;
void fragment() {
	vec4 page = vec4(0.0);
	float y = h(UV), shade = relief(UV,y), road = texture(ground,UV).a*24.0;
	bool wall = texture(walls,UV).r>0.001;
	vec2 pos = metres(UV);
	vec4 route = highway_mask(pos);
	if (route.r>0.0 && y>0.0) {
		float exposure = max(smoothstep(13.0,41.0,y),route.b*0.73);
		vec3 clay = mix(vec3(0.838,0.478,0.281),vec3(0.441,0.187,0.123),exposure)*shade;
		clay = mix(clay,vec3(0.97,0.72,0.449),smoothstep(0.15,0.72,route.g));
		if (road<5.0) clay = vec3(0.226,0.181,0.210);
		if (wall) clay *= vec3(0.52,0.37,0.46);
		lay(page,clay,route.r);
	}
	float zen = zen_mask(pos).r;
	if (zen>0.0 && y>0.0 && road>5.0 && !wall) {
		vec3 banks = zen_banks(pos,y);
		lay(page,zen_turf(banks)*shade*1.18,zen*0.88);
	} else if (zen>0.0 && y< -0.01 && y> -0.31) {
		lay(page,vec3(0.134,0.357,0.413),zen*0.80);
	}
	float waste = surface_weights(pos).a;
	if (waste>0.0 && y>0.0 && !wall) {
		float spur = local_field(waste_field,pos-waste_origin).r;
		vec3 ochre = mix(vec3(0.55,0.226,0.134),vec3(0.26,0.095,0.086),smoothstep(10.0,28.0,y))*shade;
		float lane = max(1.0-smoothstep(4.0,6.0,road),smoothstep(0.18,0.62,spur));
		lay(page,mix(ochre,vec3(0.99,0.685,0.39),lane),waste);
	}
	COLOR = page;
}
