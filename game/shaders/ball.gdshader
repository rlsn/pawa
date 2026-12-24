shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled, shadows_disabled;
// A warning that hangs in the open: a ball, or a lane when along = 1. Fills up as the time runs out.
uniform vec4 col : source_color = vec4(1.0);
uniform float prog = 0.0;
uniform float along = 0.0;
varying float h;
void vertex() { h = 0.5 + 0.5 * mix(VERTEX.y, -VERTEX.z, along); }
void fragment() {
	float f = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = col.rgb * 1.15; ALPHA = (0.10 + 0.5 * pow(f, 2.5) * (1.0 - along) + 0.10 * along + 0.24 * step(h, prog)) * col.a;
}
