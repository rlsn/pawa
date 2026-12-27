shader_type spatial;
render_mode cull_disabled, specular_disabled, world_vertex_coords;
#include "toon.gdshaderinc"

// Instance data carries the reach, a shared colony tint, phase and stiffness.
// UV.x is the warm rim of a spore or crystal. UV.y is its attachment height.
varying vec3 foliage_normal;
varying vec3 colour;
varying float pollen;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float reach = INSTANCE_CUSTOM.x;
	float d = distance(root,cam_pos);
	float hold = 1.0-smoothstep(reach*0.57,reach,d);
	float phase = INSTANCE_CUSTOM.z;
	float soft = INSTANCE_CUSTOM.w;
	vec3 delta = VERTEX-root;
	float wave = dot(root.xz,vec2(0.42,0.17))-gt*1.81;
	float gust = sin(wave+phase*0.39)+0.41*sin(wave*2.13+phase+dot(delta.xz,vec2(1.52,1.1)));
	float bend = UV.y*UV.y*soft;
	vec2 away = root.xz-hero_pos.xz;
	float step_down = (1.0-smoothstep(0.13,0.83,length(away)))*step(abs(root.y-hero_pos.y),1.24);
	delta.xz += bend*(vec2(0.060,0.021)*gust+away*step_down*0.46);
	delta.y *= 1.0-step_down*soft*0.76;
	// Keep a broad footprint as the blades sink back into the ground.
	// The last centimetres disappear entirely before the cell is culled.
	VERTEX = root+delta*vec3(sqrt(hold),hold,sqrt(hold));
	foliage_normal = NORMAL;
	float accent = INSTANCE_CUSTOM.y-0.5;
	// Retain the coral cups and pale pollen above sulphur-yellow fans.
	float lift = smoothstep(0.06,0.83,UV.y);
	float leaf = smoothstep(-0.045,0.045,COLOR.g-COLOR.r);
	vec3 tint = mix(vec3(0.69,0.81,0.32),vec3(0.952,0.962,0.393),lift);
	vec3 frond = tint*COLOR.g+vec3(0.236,0.120,0.006)*COLOR.r;
	frond += vec3(0.082,0.043,-0.048)*accent*soft*lift;
	colour = mix(COLOR.rgb*vec3(1.0,0.975,0.876),frond,leaf*(0.53+0.45*lift));
	colour *= (1.0+0.018*gust*bend)*(1.0-0.12*wet)*(0.85+0.15*hold);
	pollen = UV.x*(0.055+0.36*night);
}

void fragment() {
	// The two sides of a frond receive the same diffuse skylight.
	NORMAL = normalize((VIEW_MATRIX*vec4(foliage_normal,0.0)).xyz);
	ALBEDO = colour;
	EMISSION = colour*pollen;
	ROUGHNESS = 1.0;
}

void light() {
	float l = dot(NORMAL,LIGHT);
	float sun = 0.43*smoothstep(-0.36,0.22,l)+0.30*smoothstep(0.04,0.94,l);
	vec3 bounce = vec3(0.148,0.172,0.112)*(1.0-sun*ATTENUATION);
	DIFFUSE_LIGHT += (bounce+sun*ATTENUATION)*LIGHT_COLOR*0.3183;
}
