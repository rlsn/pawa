shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never, fog_disabled;
#include "toon.gdshaderinc"
// Hot air that takes you up: rings and streaks running along a tall tube.
uniform float tall = 100.0;
void fragment() {
	float y = (1.0 - UV.y * 2.0) * tall; float ring = smoothstep(0.10, 0.0, abs(fract(y / 9.0 - gt * 0.9) - 0.5) * 2.0);
	float streak = smoothstep(0.62, 0.9, vnoise(vec2(UV.x * 26.0, y * 0.10 - gt * 2.6)));
	ALBEDO = vec3(0.30, 1.0, 0.82); ALPHA = clamp(ring * 0.30 + streak * 0.22 + 0.035, 0.0, 1.0) * smoothstep(0.0, 6.0, tall - y);
}
