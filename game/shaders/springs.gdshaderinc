// World-space masks. RGB weights are blurred across real biome IDs, including
// shuffled maps. Local, metre-resolution textures only hold trails and planting.
// A layer of the map picture leaves out what it does not read, see mapview.gdshaderinc.
uniform sampler2D regions : filter_linear, repeat_disable;
#ifndef WITHOUT_TRAILS
uniform sampler2D springs : filter_linear, repeat_disable;
uniform sampler2D forest_field : filter_linear, repeat_disable;
uniform sampler2D coast_field : filter_linear, repeat_disable;
uniform vec2 forest_origin;
uniform vec2 coast_origin;
#endif
uniform sampler2D zen_field : filter_linear, repeat_disable;
uniform vec2 zen_origin;

#ifndef WITHOUT_ROCKLANDS
uniform sampler2D waste_field : filter_linear, repeat_disable;
uniform vec2 waste_origin;
uniform sampler2D route_field : filter_linear, repeat_disable;
uniform vec2 route_origin;
vec4 highway_mask(vec2 p) {
	vec2 uv = (p-route_origin)/vec2(textureSize(route_field,0));
	if (min(uv.x,uv.y)<0.0 || max(uv.x,uv.y)>=1.0) return vec4(0.0);
	return textureLod(route_field,uv,0.0);
}
#endif

vec4 surface_weights(vec2 p) {
	return textureLod(regions,(p+1280.0)/2560.0,0.0);
}
float coverage(vec3 weights) {
	return min(dot(weights,vec3(1.0)),1.0);
}
vec3 local_field(sampler2D tex, vec2 metres) {
	vec2 uv = metres / vec2(textureSize(tex,0));
	if (min(uv.x,uv.y) < 0.0 || max(uv.x,uv.y) >= 1.0) return vec3(0.0);
	return textureLod(tex,uv,0.0).gba;
}
vec4 zen_mask(vec2 p) {
	vec2 uv = (p-zen_origin)/vec2(textureSize(zen_field,0));
	if (min(uv.x,uv.y)<0.0 || max(uv.x,uv.y)>=1.0) return vec4(0.0);
	return textureLod(zen_field,uv,0.0);
}
#ifndef WITHOUT_TRAILS
vec4 spring_field(vec2 p, vec3 weights, out float zen) {
	// Keep narrow paths intact even where two neighbouring maps overlap.
	vec3 data = local_field(springs,p+vec2(512.0,0.0));
	data = max(data,local_field(forest_field,p-forest_origin));
	data = max(data,local_field(coast_field,p-coast_origin));
	vec4 terrace = zen_mask(p);
	zen = terrace.r;
	// Zen's blue channel holds the broad rose wash, not canopy shade.
	data = max(data,vec3(terrace.g,0.0,terrace.a));
	return vec4(coverage(weights),data);
}
#endif
