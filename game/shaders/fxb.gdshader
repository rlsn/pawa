shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled, shadows_disabled;
// Beams: origin = start, x = delta, y = (birth, life, width)
uniform float now = 0.0;
varying vec4 col; varying float age;
void vertex() {
	vec3 d = MODEL_MATRIX[0].xyz, ti = MODEL_MATRIX[1].xyz, o = MODEL_MATRIX[3].xyz;
	age = (now - ti.x) / max(ti.y, 0.001); col = COLOR;
	if (age < 0.0 || age >= 1.0) { POSITION = vec4(3.0, 3.0, 3.0, 1.0); }
	else {
		vec3 p = o + d * UV.y; vec3 view = normalize(p - CAMERA_POSITION_WORLD);
		vec3 sd = normalize(cross(normalize(d), view) + vec3(0.00001));
		p += sd * (UV.x - 0.5) * ti.z * (1.0 - age * 0.7);
		POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
	}
}
void fragment() {
	float r = abs(UV.x * 2.0 - 1.0); float core = smoothstep(0.45, 0.1, r);
	ALBEDO = (col.rgb * pow(1.0 - r, 1.5) + vec3(core)) * (1.0 - age) * col.a;
}
