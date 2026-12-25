shader_type spatial;
// The edge of a wave: a bright line where it meets the ground, and a wall that shows as you come near it.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
#include "toon.gdshaderinc"
#include "height.gdshaderinc"
uniform vec3 col : source_color = vec3(1.0, 0.3, 0.5);
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float up = w.y - max(hsample(w.xz), 0.0); if (up < 0.0) discard;
	float near = smoothstep(16.0, 3.0, distance(w, hero_pos));
	float far = 1.0 + distance(w, CAMERA_POSITION_WORLD) * 0.035;      // as wide on the screen from over there
	float line = exp(-up * 2.2 / far) + 0.6 * exp(-up * 0.3 / far);
	float bars = stripes((up - gt * 1.6) * 0.45) * exp(-up * 0.09);
	ALBEDO = mix(col, vec3(1.0), exp(-up * 5.0) * 0.6);
	ALPHA = clamp(line * 0.75 + bars * (0.16 + 0.34 * near), 0.0, 0.92);
}
