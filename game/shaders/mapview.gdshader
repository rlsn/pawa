shader_type canvas_item;
#include "springs.gdshaderinc"
uniform bool classic;
uniform sampler2D baked : source_color, filter_linear, repeat_disable;
// Draws the picture of a random map for the map page and the radar, once. The classic one is a file, made by tools/bake_world.gd.
uniform sampler2D ground : filter_linear, repeat_disable;
uniform sampler2D high : filter_nearest, repeat_disable;
uniform sampler2D walls : filter_nearest, repeat_disable;
float h(vec2 p) {
	p = clamp(p, vec2(0.0), vec2(639.99)); ivec2 i = ivec2(p); vec2 f = fract(p);
	return mix(mix(texelFetch(high, i, 0).r, texelFetch(high, i + ivec2(1, 0), 0).r, f.x), mix(texelFetch(high, i + ivec2(0, 1), 0).r, texelFetch(high, i + ivec2(1, 1), 0).r, f.x), f.y);
}
void fragment() {
	vec2 p = UV * 640.0; float y = h(p); vec4 g = texture(ground, UV); vec3 c = g.rgb;
	float shade = clamp(1.0 + (h(p - 1.0) - y) * -0.06, 0.5, 1.4);
	if (y < 0.0) { c = mix(vec3(0.184, 0.471, 0.722), vec3(0.110, 0.310, 0.541), clamp(-y / 20.0, 0.0, 1.0)); shade = 1.0; }
	else if (g.a * 24.0 < 5.0) c = vec3(0.290, 0.302, 0.341);
	if (texture(walls, UV).r > 0.001) c = vec3(0.133, 0.141, 0.173);
	vec3 page = classic ? texture(baked,UV).rgb : c*shade;
	vec4 path = spring_field(UV * 2560.0 - 1280.0);
	if (y > 0.0 && g.a*24.0 > 5.0) page = mix(page,vec3(0.85,0.72,0.48),smoothstep(0.22,0.68,path.g)*path.r);
	COLOR = vec4(page,1.0);
}
