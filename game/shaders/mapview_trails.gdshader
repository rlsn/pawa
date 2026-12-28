shader_type canvas_item;
// Third layer: the footpaths.
#define WITHOUT_ROCKLANDS
#include "springs.gdshaderinc"
#include "mapview.gdshaderinc"
void fragment() {
	vec2 pos = metres(UV);
	float zen;
	vec4 path = spring_field(pos,surface_weights(pos).rgb,zen);
	bool open = h(UV) > 0.0 && texture(ground,UV).a*24.0 > 5.0;
	COLOR = vec4(0.85,0.72,0.48,open ? smoothstep(0.22,0.68,path.g)*path.r : 0.0);
}
