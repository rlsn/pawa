shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
#include "lady.gdshaderinc"
// The ink around her: the same body, a little larger and seen from the inside.
uniform float dissolve = 0.0;
uniform float ink = 0.005;
varying float gone;
void vertex() {
	float mat = COLOR.a; vec3 p = swayed(VERTEX, UV, mat); gone = clamp((p.y + 0.4) / 2.4, 0.0, 1.0) * 0.55 + 0.2;
	if (mat > 0.875 && mat < 0.94) gone = -1.0;
	float skip = step(mat, 0.1) + step(0.75, mat) * step(mat, 0.93);
	float far = length((MODELVIEW_MATRIX * vec4(p, 1.0)).xyz);
	float hair = step(0.4, mat) * step(mat, 0.6);
	VERTEX = p + NORMAL * ink * (1.0 - 0.2 * hair) * clamp(far * 0.055, 0.5, 3.5) * (1.0 - skip) - NORMAL * 0.004 * skip;
}
void fragment() { if (gone < dissolve) discard; ALBEDO = mix(vec3(0.17, 0.06, 0.07), COLOR.rgb * 0.42, 0.72); }
