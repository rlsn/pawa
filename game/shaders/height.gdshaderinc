global uniform sampler2D height_tex : filter_nearest, repeat_disable;
global uniform sampler2D map_tex : source_color, filter_linear, repeat_disable;
// Height vertices include both endpoints. The road texture samples cell centres.
float height_scale() { return float(textureSize(height_tex,0).x-1)/2560.0; }
vec2 height_grid(vec2 xz) { return (xz+1280.0)*height_scale(); }
float hfetch(ivec2 c) { return texelFetch(height_tex, clamp(c, ivec2(0), textureSize(height_tex,0)-ivec2(1)), 0).r; }
float hsample(vec2 xz) {
	vec2 g = height_grid(xz); ivec2 i = ivec2(floor(g)); vec2 f = g - vec2(i);
	float a = hfetch(i), b = hfetch(i + ivec2(1, 0)), c = hfetch(i + ivec2(0, 1)), d = hfetch(i + ivec2(1, 1));
	// the same two triangles as the ground itself, see World.height()
	return f.x + f.y <= 1.0 ? a + (b - a) * f.x + (c - a) * f.y : d + (c - d) * (1.0 - f.x) + (b - d) * (1.0 - f.y);
}
vec4 mapsample(vec2 xz) { return textureLod(map_tex, (xz + 1280.0) / 2560.0, 0.0); }
