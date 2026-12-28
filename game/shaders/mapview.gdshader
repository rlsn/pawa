shader_type canvas_item;
// First layer: land, sea, roads and houses. The classic map has a file for it, made by tools/bake_world.gd.
#include "mapview.gdshaderinc"
uniform bool classic;
uniform sampler2D baked : source_color, filter_linear, repeat_disable;
uniform sampler2D walls : filter_nearest, repeat_disable;
void fragment() {
	float y = h(UV); vec4 g = texture(ground, UV); vec3 c = g.rgb;
	if (y < 0.0) c = mix(vec3(0.184, 0.471, 0.722), vec3(0.110, 0.310, 0.541), clamp(-y / 20.0, 0.0, 1.0));
	else if (g.a * 24.0 < 5.0) c = vec3(0.290, 0.302, 0.341);
	if (texture(walls, UV).r > 0.001) c = vec3(0.133, 0.141, 0.173);
	COLOR = vec4(classic ? texture(baked,UV).rgb : c*relief(UV,y),1.0);
}
