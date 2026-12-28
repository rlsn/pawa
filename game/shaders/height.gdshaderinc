global uniform sampler2D height_tex : filter_nearest, repeat_disable;
global uniform sampler2D map_tex : source_color, filter_linear, repeat_disable;
// Height vertices include both endpoints. The road texture samples cell centres.
float height_scale() { return float(textureSize(height_tex,0).x-1)/2560.0; }
vec2 height_grid(vec2 xz) { return (xz+1280.0)*height_scale(); }
float hfetch(ivec2 c) { return texelFetch(height_tex, clamp(c, ivec2(0), textureSize(height_tex,0)-ivec2(1)), 0).r; }
float hsample(vec2 xz) {
	vec2 g = height_grid(xz); ivec2 i = ivec2(floor(g)); vec2 f = g - vec2(i);
	// Both triangles share the diagonal. Fetch only the third corner in use.
	bool lower = f.x + f.y <= 1.0;
	float apex = hfetch(i + (lower ? ivec2(0) : ivec2(1)));
	float b = hfetch(i + ivec2(1, 0)), c = hfetch(i + ivec2(0, 1));
	return lower ? apex + (b - apex) * f.x + (c - apex) * f.y : apex + (c - apex) * (1.0 - f.x) + (b - apex) * (1.0 - f.y);
}
// The terrace in the lake, see world/terrace.gd: the ground is lifted to its floor while it is up, and nothing grows there.
bool on_marble(vec2 xz, float h) { return length(xz) <= 127.0 && abs(h - 2.4) <= 0.02; }
vec4 mapsample(vec2 xz) { return textureLod(map_tex, (xz + 1280.0) / 2560.0, 0.0); }
