shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The arc a swing leaves behind. UV.x runs along the swing, UV.y from the hand out to the tip.
uniform vec3 col : source_color; uniform float prog; uniform float cone; uniform float len; uniform float flip; uniform float dip; uniform float show = 1.0;      // dip: how much lower it starts at the hand, so that there is something to see from behind
void vertex() { float a = (UV.x - 0.5) * cone * flip; float r = mix(0.3, 1.0, UV.y) * len; VERTEX = vec3(sin(a) * r, (UV.y - 1.0) * dip, -cos(a) * r); }
void fragment() {
	float d = prog * 1.55 - UV.x;      // how long ago the edge came past here
	float trail = step(0.0, d) * (1.0 - smoothstep(0.1, 0.75, d));
	float tip = smoothstep(0.0, 0.6, UV.y) * (1.0 - smoothstep(0.95, 1.0, UV.y));
	float rim = smoothstep(0.86, 0.9, UV.y) * (1.0 - smoothstep(0.93, 0.97, UV.y));
	ALBEDO = mix(col, vec3(1.0), clamp((1.0 - smoothstep(0.0, 0.07, d)) * 0.8 + rim * 0.9, 0.0, 1.0));
	ALPHA = trail * mix(tip, 1.0, 0.15) * 0.95 * show;
}
