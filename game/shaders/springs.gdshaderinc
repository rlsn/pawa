// Local atlas in metres. See Springs.ORIGIN / SIZE. No colour-space conversion.
uniform sampler2D springs : filter_linear, repeat_disable;
vec4 spring_field(vec2 pos) {
	vec2 uv = (pos + vec2(512.0, 0.0)) / vec2(1024.0, 800.0);
	return textureLod(springs, uv, 0.0) * step(0.0,min(uv.x,uv.y)) * step(max(uv.x,uv.y),1.0);
}
