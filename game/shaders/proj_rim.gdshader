shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, shadows_disabled;
// A dark shell around hostile shots only. It reads as a different object on snow, in the dark and without colour.
void vertex() {
	float foe = step(1.5, INSTANCE_CUSTOM.a);
	VERTEX = (VERTEX * 1.12 + normalize(VERTEX + vec3(1e-5)) * 0.10) * foe;
}
void fragment() { ALBEDO = vec3(0.028, 0.0, 0.045); }
