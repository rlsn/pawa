shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_premul_alpha, fog_disabled, shadows_disabled;
// Expanding blast shells (mode 0) and flat shock rings (mode 1).
uniform float now = 0.0;
varying vec4 col; varying float age; varying flat float mode; varying vec3 lp; varying vec3 wn;
void vertex() {
	vec3 ti = MODEL_MATRIX[0].xyz, e = MODEL_MATRIX[1].xyz, o = MODEL_MATRIX[3].xyz;
	float t = now - ti.x; age = t / max(ti.y, 0.001); mode = e.x; lp = VERTEX; wn = VERTEX;
	if (age < 0.0 || age >= 1.0) { POSITION = vec4(3.0, 3.0, 3.0, 1.0); }
	else {
		float k = 1.0 - pow(1.0 - age, 3.0);
		vec3 p = VERTEX * ti.z * mix(0.25, 1.0, k);
		if (mode > 0.5) p.y *= 0.05;
		POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(o + p, 1.0);
	}
	col = COLOR;
}
void fragment() {
	vec3 vn = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	float f = 1.0 - abs(vn.z);
	float a = mode > 0.5 ? smoothstep(0.25, 0.0, abs(lp.y)) * 0.8 : pow(f, 1.6) * 0.9 + (1.0 - smoothstep(0.0, 0.25, age)) * 0.4;
	a *= (1.0 - age) * (1.0 - age);
	ALBEDO = mix(col.rgb, vec3(1.0), (1.0 - smoothstep(0.0, 0.18, age)) * 0.5) * a * col.a; ALPHA = a * 0.35 * col.a;
}
