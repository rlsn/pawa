shader_type spatial;
render_mode unshaded, cull_disabled;
global uniform float gt;

varying float heat;

void vertex() {
	float seed = dot(MODEL_MATRIX[3].xz, vec2(0.31, 0.47));
	float phase = COLOR.r * 17.0 + seed;
	if (COLOR.b > 0.5) {
		float age = fract(gt * (0.65 + 0.14 * sin(phase)) + COLOR.r + seed);
		VERTEX *= sin(age * PI);
		VERTEX.y += 0.52 + age * (1.65 + 0.24 * sin(phase));
		VERTEX.xz += vec2(cos(phase + age * 2.4), sin(phase + age * 3.1)) * (0.28 + 0.27 * age);
		heat = 1.0 - age;
	} else {
		float h = (VERTEX.y - 0.29) / (1.5 * COLOR.g);
		float wave = gt * 6.4 + phase - 4.8 * h;
		VERTEX.xz += h * vec2(0.16 * sin(wave), 0.13 * cos(wave * 1.21));
		VERTEX.y += h * (0.13 * sin(gt * 8.2 + phase) + 0.075 * cos(wave * 1.7));
		heat = 1.0 - h + 0.10 * sin(wave) - 0.19 * COLOR.r;
	}
}

void fragment() {
	float hot = clamp(heat + 0.22 * (abs(dot(NORMAL, VIEW)) - 0.65), 0.0, 1.0);
	vec3 flame = mix(vec3(1.0, 0.105, 0.025), vec3(1.0, 0.38, 0.035), smoothstep(0.0, 0.52, hot));
	ALBEDO = mix(flame, vec3(1.0, 0.79, 0.19), smoothstep(0.54, 0.97, hot));
}
