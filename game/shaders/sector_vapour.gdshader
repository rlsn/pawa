shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
#include "toon.gdshaderinc"

varying vec2 ground;
varying float amount;
varying float phase;

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float radius = length(MODEL_MATRIX[0].xyz);
	float height = length(MODEL_MATRIX[1].xyz);
	float dist = distance(cam_pos,base);
	// Fade on approach to keep the aiming plane and the player clear.
	float near = max(3.0,0.56*radius);
	amount = smoothstep(near,near*2.53,dist)*(1.0-smoothstep(94.0,184.0,dist));
	amount *= 1.0-smoothstep(0.38,0.78,abs(cam_pos.y-base.y)/max(dist,0.01));
	phase = hash21(base.xz);
	vec2 east = INV_VIEW_MATRIX[0].xz;
	ground = base.xz+east*VERTEX.x*radius;
	vec3 world = vec3(ground.x,base.y+(VERTEX.y+0.59)*height,ground.y);
	if (amount<0.002) world = base;
	POSITION = PROJECTION_MATRIX*VIEW_MATRIX*vec4(world,1.0);
}

void fragment() {
	vec2 p = ground*0.193-vec2(0.21,-0.051)*gt;
	vec2 f = UV*2.0-1.0;
	float wisp = vnoise(p+phase*12.7);
	float curl = vnoise(p*2.24+vec2(wisp,3.0*f.y-gt*0.096));
	float fall = abs(f.y-0.21+0.72*(wisp-0.5)+0.25*(curl-0.5));
	float density = 1.0-smoothstep(0.0,0.87,fall+f.x*f.x);
	density *= smoothstep(-1.0,-0.45,f.y)*(1.0-smoothstep(0.54,1.0,f.y));
	vec3 mist = mix(vec3(0.769,0.818,0.206),vec3(1.0,0.931,0.494),wisp);
	ALBEDO = mix(mist,vec3(0.449,0.598,0.132),night);
	ALPHA = density*amount*(0.147+0.26*curl)*(1.0-0.64*wet);
}
