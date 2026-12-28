shader_type canvas_item;
// Fourth layer: the marsh of Sector 7.
#include "toon.gdshaderinc"
#include "mapview.gdshaderinc"
uniform sampler2D walls : filter_nearest, repeat_disable;
uniform sampler2D geology : filter_linear_mipmap, repeat_disable;
#include "sector_field.gdshaderinc"
void fragment() {
	COLOR = vec4(0.0);
	float y = h(UV);
	vec3 seep = sector_field(metres(UV));
	if (seep.x>0.0 && y> -3.0) {
		vec3 marsh = mix(vec3(0.404,0.487,0.176),vec3(0.711,0.739,0.224),seep.z)*relief(UV,y);
		if (y<0.0) marsh = vec3(0.175,0.346,0.235);
		if (texture(ground,UV).a*24.0<5.0) marsh = vec3(0.785,0.755,0.699);
		if (texture(walls,UV).r>0.001) marsh = vec3(0.207,0.229,0.151);
		COLOR = vec4(marsh,seep.x*smoothstep(-3.0,-0.3,y));
	}
}
