global uniform sampler2D height_tex : filter_nearest, repeat_disable;
global uniform sampler2D map_tex : source_color, filter_linear, repeat_disable;
float hfetch(ivec2 c) { return texelFetch(height_tex, clamp(c, ivec2(0), ivec2(640)), 0).r; }
float hsample(vec2 xz) {
	vec2 g = (xz + 1280.0) / 4.0; ivec2 i = ivec2(floor(g)); vec2 f = g - vec2(i);
	return mix(mix(hfetch(i), hfetch(i + ivec2(1, 0)), f.x), mix(hfetch(i + ivec2(0, 1)), hfetch(i + ivec2(1, 1)), f.x), f.y);
}
vec4 mapsample(vec2 xz) { return textureLod(map_tex, (xz + 1280.0) / 2560.0, 0.0); }
