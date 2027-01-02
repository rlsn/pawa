shader_type spatial;
// Light over a drop: a pillar that turns to the camera with a glow behind the icon, a ring on the ground, and for the best ones rays behind the icon.
// Mixed, not added, so the colour survives a bright sky.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform vec3 col : source_color = vec3(1.0);
uniform float high = 5.0;
uniform float wide = 0.2;
uniform float power = 0.8;
uniform float ring = 1.0;
uniform float rays = 0.0;
uniform float rank = 0.0;
varying vec2 at;
varying flat float part;
varying flat float grow;
void vertex() {
	// VERTEX is a unit quad: x -1..1, y 0..1, and z says which of the three it is. Real size comes from the uniforms, and from the height of the node how far it has grown.
	vec3 o = MODEL_MATRIX[3].xyz; vec3 to = CAMERA_POSITION_WORLD - o; vec3 side = normalize(vec3(to.z, 0.0, -to.x) + vec3(1e-4, 0.0, 0.0));
	part = VERTEX.z; grow = length(MODEL_MATRIX[1].xyz); vec2 q = vec2(VERTEX.x, VERTEX.y * 2.0 - 1.0);
	if (part < 0.5) {
		at = vec2(VERTEX.x * 1.3, VERTEX.y * high);
		VERTEX = o + side * at.x + vec3(0.0, at.y, 0.0);
	} else if (part < 1.5) { at = q; VERTEX = o + vec3(q.x, 0.0, q.y) * ring * grow + vec3(0.0, 0.34, 0.0); }      // above the grass
	else { at = q; VERTEX = o + vec3(0.0, 0.95, 0.0) + (INV_VIEW_MATRIX[0].xyz * q.x + INV_VIEW_MATRIX[1].xyz * q.y) * rays * grow; }
	VERTEX = (VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += normalize(VERTEX) * (part < 0.5 ? 0.45 : (part < 1.5 ? -0.35 : 0.6));      // just behind the icon, so it keeps its own colours. The ring comes forward, or a slope would swallow half of it
	MODELVIEW_MATRIX = mat4(1.0); MODELVIEW_NORMAL_MATRIX = mat3(1.0);
}
void fragment() {
	vec3 deep = pow(col, vec3(1.5));                 // richer than the menu colour, or green and blue vanish against grass and sky
	float lit = clamp(grow, 0.0, 1.0);
	if (part < 0.5) {
		float far = max(1.0, -VERTEX.z / 45.0);          // stays a visible line from a distance
		float top = high * max(grow, 0.01);
		float x = abs(at.x) / (wide * far * mix(2.2, 1.0, lit));
		float up = clamp(at.y / top, 0.0, 1.0);
		float run = 0.5 + 0.5 * sin(at.y * 2.4 - TIME * (5.0 + rank));      // light that climbs
		float beam = exp(-x * x * 1.6) * pow(1.0 - up, 0.8) * smoothstep(0.0, 0.15, at.y) * (1.0 - 0.28 * run) * smoothstep(0.02, 0.2, lit);
		float core = exp(-x * x * 9.0) * pow(1.0 - up, 2.5) * (0.5 + run * (0.25 + 0.2 * rank));
		float halo = exp(-dot(at - vec2(0.0, 0.95), at - vec2(0.0, 0.95)) * 3.2) * 0.75;
		ALBEDO = mix(deep, vec3(1.0), clamp(core * (0.3 + 0.08 * rank), 0.0, 0.85));
		ALPHA = clamp(max(beam, halo) * power, 0.0, 1.0) * smoothstep(1.3, 1.0, abs(at.x));
	} else if (part < 1.5) {
		float r = length(at); float a = atan(at.y, at.x) / 6.28318;
		float pool = exp(-r * r * 4.5) * 0.5;
		float line = smoothstep(0.07, 0.0, abs(r - 0.66));
		float marks = smoothstep(0.05, 0.02, abs(r - 0.84)) * step(0.45, fract((a + TIME * 0.06) * (6.0 + 2.0 * rank))) * step(0.5, rank);
		float p = fract(TIME * (0.45 + 0.08 * rank)); float wave = smoothstep(0.10, 0.0, abs(r - p)) * (1.0 - p) * step(1.5, rank);
		float v = max(max(pool, line * 0.85), max(marks * 0.9, wave * 0.8));
		ALBEDO = mix(deep, vec3(1.0), line * 0.25 + wave * 0.3);
		ALPHA = v * power * lit * smoothstep(1.0, 0.95, r);
	} else {
		float r = length(at); float a = atan(at.y, at.x);
		float n = smoothstep(0.45, 0.95, 0.5 + 0.5 * sin(a * 7.0 + TIME * 0.7)) + 0.8 * smoothstep(0.55, 1.0, 0.5 + 0.5 * sin(a * 4.0 - TIME * 0.45));
		ALBEDO = mix(mix(deep, col, 0.5), vec3(1.0), 0.6 * exp(-r * 4.0));
		ALPHA = clamp(n * 0.95 * pow(max(1.0 - r, 0.0), 1.1) * smoothstep(0.05, 0.25, r), 0.0, 0.85) * lit;
	}
}
