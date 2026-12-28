// The picture of the world for the map page and the radar, drawn once in four layers, see World._draw_picture().
// Browsers have 16 texture slots. The 2D renderer gives a material the ones from 1 up and binds textures of its own
// from 8 up, so a layer that declares more than 7 loses some without an error. tools/test_world.gd counts them.
uniform sampler2D ground : filter_linear, repeat_disable;
uniform sampler2D high : filter_nearest, repeat_disable;
float h(vec2 uv) {
	vec2 cells = vec2(textureSize(high,0)-ivec2(1));
	vec2 p = clamp(uv*cells,vec2(0.0),cells-0.001);
	ivec2 i = ivec2(p); vec2 f = fract(p);
	return mix(mix(texelFetch(high, i, 0).r, texelFetch(high, i + ivec2(1, 0), 0).r, f.x), mix(texelFetch(high, i + ivec2(0, 1), 0).r, texelFetch(high, i + ivec2(1, 1), 0).r, f.x), f.y);
}
float relief(vec2 uv, float y) { return y < 0.0 ? 1.0 : clamp(1.0 + (h(uv - 4.0/2560.0) - y) * -0.06, 0.5, 1.4); }
vec2 metres(vec2 uv) { return uv * 2560.0 - 1280.0; }
// The same as mixing c into what is below, for a layer with more than one colour.
void lay(inout vec4 page, vec3 c, float a) {
	float all = a + page.a*(1.0-a);
	if (all > 0.0) page = vec4(mix(page.rgb,c,a/all),all);
}
