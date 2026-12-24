shader_type canvas_item;
render_mode blend_disabled;
// The fog on the map page: thick where nobody has been, with a ragged edge. See core/fog.gd.
uniform sampler2D seen : filter_linear, repeat_disable;
uniform float side = 128.0;
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float cloud(vec2 p) { return noise(p) * 0.5 + noise(p * 2.03 + 7.1) * 0.3 + noise(p * 4.1 + 3.7) * 0.2; }
void fragment() {
	float v = 0.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) v += texture(seen, UV + vec2(float(x), float(y)) * 1.1 / side).r;
	v /= 9.0;
	float ragged = cloud(UV * 22.0), big = cloud(UV * 7.0 + ragged * 0.35);
	float thick = 1.0 - smoothstep(0.30, 0.62, v + (ragged - 0.5) * 0.5);
	vec3 c = mix(vec3(0.20, 0.21, 0.34), vec3(0.43, 0.46, 0.64), smoothstep(0.25, 0.75, big));
	c = mix(c, vec3(0.74, 0.77, 0.90), (1.0 - abs(thick * 2.0 - 1.0)) * 0.55);      // the rim catches the light
	COLOR = vec4(c, thick * 0.985);
}
