shader_type spatial;
// Light over a drop: a pillar that turns to the camera, plus a glow behind the icon. Mixed, not added, so the colour survives a bright sky.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform vec3 col : source_color = vec3(1.0);
uniform float high = 5.0;
uniform float wide = 0.2;
uniform float power = 0.8;
varying vec2 at;
void vertex() {
	// VERTEX is a unit quad: x -1..1, y 0..1. Real size comes from the uniforms.
	vec3 o = MODEL_MATRIX[3].xyz; vec3 to = CAMERA_POSITION_WORLD - o; vec3 side = normalize(vec3(to.z, 0.0, -to.x) + vec3(1e-4, 0.0, 0.0));
	at = vec2(VERTEX.x * 1.3, VERTEX.y * high);
	VERTEX = o + side * at.x + vec3(0.0, at.y, 0.0);
	VERTEX = (VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += normalize(VERTEX) * 0.45;             // just behind the icon, so it keeps its own colours
	MODELVIEW_MATRIX = mat4(1.0); MODELVIEW_NORMAL_MATRIX = mat3(1.0);
}
void fragment() {
	float far = max(1.0, -VERTEX.z / 45.0);          // stays a visible line from a distance
	float x = abs(at.x) / (wide * far);
	float up = at.y / high;
	float beam = exp(-x * x * 1.6) * pow(1.0 - up, 0.8) * smoothstep(0.0, 0.15, at.y);
	float core = exp(-x * x * 9.0) * pow(1.0 - up, 2.5);
	float halo = exp(-dot(at - vec2(0.0, 0.75), at - vec2(0.0, 0.75)) * 3.2) * 0.75;
	vec3 deep = pow(col, vec3(1.5));                 // richer than the menu colour, or green and blue vanish against grass and sky
	ALBEDO = mix(deep, vec3(1.0), core * 0.3);
	ALPHA = clamp(max(beam, halo) * power, 0.0, 1.0) * smoothstep(1.3, 1.0, abs(at.x));
}
