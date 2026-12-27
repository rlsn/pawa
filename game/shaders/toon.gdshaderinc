global uniform float gt;
global uniform float night;
global uniform float wet;
global uniform vec3 cam_pos;
global uniform vec3 hero_pos;

float hash21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1, 0)), f.x), mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1, 1)), f.x), f.y);
}
// Project the same broken spots of light across stems, tree trunks and soil.
float canopy_light(vec2 p) {
	float pool = vnoise(p*vec2(0.16,0.23));
	float fleck = vnoise(p*vec2(0.89,1.16)+pool);
	return smoothstep(0.42,0.66,pool*0.72+fleck*0.28);
}
// step(0.5, fract(x)) that fades to its average instead of shimmering once a stripe is thinner than a pixel
float stripes(float x) {
	float w = fwidth(x);
	return mix(1.0 - smoothstep(0.25 - w * 0.5, 0.25 + w * 0.5 + 1e-4, abs(fract(x - 0.25) - 0.5)), 0.5, smoothstep(0.4, 1.0, w));
}
vec3 toon_light(vec3 n, vec3 l, float att, vec3 col) {
	float nl = dot(n, l);
	float b = smoothstep(-0.05, 0.12, nl) * 0.72 + smoothstep(0.42, 0.62, nl) * 0.28;
	return b * att * col * 0.3183;
}
