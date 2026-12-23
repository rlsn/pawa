shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_premul_alpha, fog_disabled, shadows_disabled;
// Stateless particles: each instance is written once at birth, then flies on the GPU.
// x = velocity, y = (birth, life, gravity), z = (size0, size1, drag), w = origin
// custom = (additive, spin, stretch, shape)
uniform float now = 0.0;
varying vec4 col; varying flat float shape; varying float age; varying flat float add;
void vertex() {
	vec3 v0 = MODEL_MATRIX[0].xyz, ti = MODEL_MATRIX[1].xyz, sz = MODEL_MATRIX[2].xyz, o = MODEL_MATRIX[3].xyz;
	float t = now - ti.x; age = t / max(ti.y, 0.001);
	if (age < 0.0 || age >= 1.0) { POSITION = vec4(3.0, 3.0, 3.0, 1.0); }
	else {
		float dr = sz.z;
		float it = dr > 0.01 ? (1.0 - exp(-dr * t)) / dr : t;
		vec3 p = o + v0 * it + vec3(0.0, -0.5 * ti.z * t * t, 0.0);
		vec3 vel = v0 * exp(-dr * t) + vec3(0.0, -ti.z * t, 0.0);
		float s = mix(sz.x, sz.y, age) * smoothstep(0.4, 3.5, distance(p, CAMERA_POSITION_WORLD));
		vec3 right = INV_VIEW_MATRIX[0].xyz, upv = INV_VIEW_MATRIX[1].xyz;
		vec2 q = VERTEX.xy;
		if (INSTANCE_CUSTOM.z > 0.01) {
			vec3 d = normalize(vel + vec3(0.0001)); vec3 view = normalize(p - CAMERA_POSITION_WORLD);
			vec3 sd = normalize(cross(d, view) + vec3(0.00001));
			p += sd * q.x * s + d * q.y * s * (1.0 + INSTANCE_CUSTOM.z * length(vel) * 0.06);
		} else {
			float a = INSTANCE_CUSTOM.y * t + INSTANCE_CUSTOM.y * 7.0; float c = cos(a), sn = sin(a);
			q = vec2(q.x * c - q.y * sn, q.x * sn + q.y * c);
			p += (right * q.x + upv * q.y) * s;
		}
		POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
	}
	col = COLOR; shape = INSTANCE_CUSTOM.w; add = INSTANCE_CUSTOM.x;
}
void fragment() {
	vec2 u = UV * 2.0 - 1.0; float r = length(u); float a;
	if (shape < 0.5) a = pow(max(1.0 - r, 0.0), 1.6);
	else if (shape < 1.5) a = 1.0;
	else if (shape < 2.5) a = smoothstep(1.0, 0.75, r) ;
	else a = smoothstep(1.0, 0.94, r) * smoothstep(0.72, 0.82, r);
	float fade = shape > 0.5 && shape < 2.5 ? smoothstep(1.0, 0.7, age) : (1.0 - age);
	a *= fade * col.a;
	vec3 c = col.rgb * (shape < 0.5 ? 1.0 + pow(max(1.0 - r, 0.0), 5.0) * 1.5 : 1.0);
	ALBEDO = c * a; ALPHA = a * (1.0 - add);
}
