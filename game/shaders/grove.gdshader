shader_type spatial;
render_mode specular_disabled;
#include "toon.gdshaderinc"

// Shape and colour come from the mesh. Light a whole spray of leaves as a unit.
varying vec3 wp;
varying vec3 tint;
varying float foliage;
varying float stone;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	tint = COLOR.rgb;
	foliage = 1.0 - step(0.96,COLOR.a);
	stone = step(0.96,COLOR.a) * (1.0-step(0.995,COLOR.a));
	float gust = sin(dot(wp.xz,vec2(0.32,0.19))-gt*2.3);
	VERTEX.xz += vec2(0.23,0.075)*(1.0-COLOR.a)*gust*foliage;
}
void fragment() {
	float dist = distance(cam_pos,wp);
	// Fade only leaves caught between the camera and the character. A soft
	// stippled edge keeps the grove opaque everywhere else, including the rocks.
	if (foliage > 0.5 && dist < 8.0) {
		vec3 ray = hero_pos + vec3(0.0,1.08,0.0) - cam_pos;
		float t = dot(wp-cam_pos,ray) / max(dot(ray,ray),0.01);
		if (t > 0.0 && t < 1.12) {
			float lateral = length(wp-cam_pos-ray*t);
			float radius = mix(1.45,0.78,t);
			float fade = (1.0-smoothstep(radius*0.72,radius,lateral)) * (1.0-smoothstep(0.94,1.12,t));
			float grain = fract(52.982 * fract(dot(floor(FRAGCOORD.xy),vec2(0.06711,0.00584))));
			if (grain < fade) discard;
		}
	}
	// Paint small paired leaves only in patches along the sunlit crowns.
	float wash = vnoise(wp.xz*0.34 + wp.y*vec2(0.20,0.43));
	vec3 painted = tint * (0.974 + wash*0.047);
	if (foliage > 0.5 && dist < 64.0) {
		vec2 uv = (wp.xz + wp.y*vec2(0.49,1.15))*2.4;
		uv.x += floor(uv.y)*0.41;
		float seed = hash21(floor(uv));
		vec2 xy = fract(uv)-0.5;
		xy.y -= (seed-0.5)*0.36;
		xy.y -= 0.56*abs(xy.x);
		vec2 leaf = vec2((abs(xy.x)-0.144)*7.1, xy.y*11.0);
		float stroke = 1.0 - smoothstep(0.52,1.11,dot(leaf,leaf));
		float spray = smoothstep(0.38,0.73,wash)*smoothstep(0.24,0.61,seed);
		float local = 1.0 - smoothstep(18.0,64.0,dist);
		painted += vec3(0.080,0.066,0.027) * stroke * spray * local;
	}
	painted += foliage*vec3(0.020,0.018,0.008)*smoothstep(0.40,0.79,wash);
	ALBEDO = painted*(1.0-wet*0.16);
	ROUGHNESS = 1.0;
}
void light() {
	float sun = dot(NORMAL,LIGHT);
	float solid = 0.075+0.81*smoothstep(-0.24,0.68,sun);
	float leaf = 0.15+0.54*smoothstep(-0.29,0.82,sun);
	float band = mix(solid,leaf,foliage);
	float shade = mix(ATTENUATION,1.0,0.14*foliage+0.08*stone);
	DIFFUSE_LIGHT += band*shade*LIGHT_COLOR*0.3183;
}
