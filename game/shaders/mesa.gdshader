shader_type spatial;
render_mode specular_disabled;
#include "toon.gdshaderinc"
#include "height.gdshaderinc"
uniform sampler2D mineral : filter_linear_mipmap, repeat_enable;
varying vec3 p;
varying vec3 face;
void vertex() {
	p = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	face = MODEL_NORMAL_MATRIX*NORMAL;
}
// Differentiate the mineral relief on the face itself. Limiting the slope
// keeps narrow cuts from glittering at a grazing angle on the horizon.
vec3 eroded_normal(vec3 point, vec3 n, float relief) {
	vec3 dx = dFdx(point);
	vec3 dy = dFdy(point);
	vec3 u = cross(dy,n);
	vec3 v = cross(n,dx);
	float det = dot(dx,u);
	vec3 grad = sign(det)*(u*dFdx(relief)+v*dFdy(relief));
	return normalize(n-grad/max(max(abs(det),0.000001),1.9*length(grad)));
}

void fragment() {
	vec3 n = normalize(face);
	float upper = smoothstep(0.27,0.83,n.y);
	float near_field = 1.0-smoothstep(38.0,135.0,distance(cam_pos,p));
	// Blend three projections of the same chip field. The old interpolated
	// UV collapsed along bevels, pulling the flecks into long streaks.
	vec3 weight = n*n;
	weight *= weight;
	weight /= dot(weight,vec3(1.0));
	vec3 tex = texture(mineral,p.zy/19.0).gba*weight.x
		+texture(mineral,p.xz/19.0).gba*weight.y
		+texture(mineral,p.xy/19.0).gba*weight.z-0.5;
	float flow = vnoise(p.xz*0.073);
	float run = dot(p.xz,vec2(0.84,-0.54));
	float level = p.y+dot(p.xz,vec2(0.068,-0.039))+flow*0.82;
	float drift = vnoise(vec2(run*0.042,level*0.16));
	float wash = vnoise(vec2(run*0.39+drift*0.32,level*0.058));
	float grit = texture(mineral,vec2(run*0.12,level*0.18)+0.007*tex.zy).g-0.5;
	// Soft beds erode into interrupted recesses. The hard side of each
	// seam holds a thin pale edge, and vertical joints stop at the next bed.
	float course = level*0.46+0.19*wash+0.11*tex.z+0.06*grit;
	float part = fract(course)-0.5;
	float bed = vnoise(vec2(run*0.18,level*0.74+0.29*wash+0.28*tex.y));
	float mask = smoothstep(0.31,0.74,0.51*bed+0.49*wash+0.34*tex.x);
	mask *= (1.0-smoothstep(0.041,0.23,fwidth(course)))*(1.0-upper);
	float seam = (1.0-smoothstep(0.005,0.034,abs(part)))*mask;
	float rim = (1.0-smoothstep(0.005,0.043,abs(part-0.052)))*mask;
	float joint = dot(p.xz,vec2(0.117,0.33))-level*0.031+0.17*flow+0.052*bed+0.033*tex.z;
	float slit = fract(joint)-0.5;
	float split = smoothstep(0.49,0.71,0.43*bed+0.57*drift+0.16*grit);
	split *= (1.0-upper)*(1.0-smoothstep(0.009,0.073,fwidth(joint)));
	float crack = split*(1.0-smoothstep(0.002,0.014,abs(slit)));
	rim += split*(1.0-smoothstep(0.001,0.012,abs(slit+0.018)));
	// Oxidised rain streaks over blue slate, washed limestone on the tops.
	float tint = smoothstep(0.16,0.87,0.48*drift+0.23*wash+0.13*bed+0.16*COLOR.g);
	vec3 stone = mix(vec3(0.128,0.129,0.158),vec3(0.325,0.312,0.298),tint);
	float iron = smoothstep(0.51,0.72,0.42*flow+0.58*wash+0.19*tex.z);
	stone += vec3(0.057,0.014,-0.012)*iron;
	stone = mix(stone,vec3(0.480,0.453,0.407),upper*(0.40+0.35*drift));
	stone *= (0.64+0.38*COLOR.r)*(0.74+0.44*COLOR.b);
	float vein = vnoise(vec2(run*0.87+0.9*wash,level*0.23+0.18*tex.z));
	stone += (0.015+0.038*near_field)*vec3(1.0,0.89,0.78)*smoothstep(0.48,0.76,vein+0.1*grit);
	stone *= 0.88+0.23*bed+0.38*tex.x+0.46*tex.y+0.22*tex.z+0.53*grit;
	stone *= 1.0-0.41*seam-0.60*crack;
	stone += vec3(0.106,0.094,0.083)*rim;
	float above = p.y-hsample(p.xz);
	float skirt = 1.0-smoothstep(0.03,0.85+flow*1.55,above+tex.z*0.72);
	stone = mix(stone,vec3(0.253,0.157,0.127)*(0.88+0.23*flow+0.48*tex.y),skirt*0.52);
	stone *= 0.63+0.37*smoothstep(0.01,0.60,above);
	float relief = 0.026*tex.y+0.018*tex.x+0.023*grit+0.046*bed;
	relief += 0.014*rim-0.028*seam-0.034*crack;
	NORMAL = eroded_normal(VERTEX,NORMAL,relief*near_field);
	ALBEDO = stone*(1.0-0.16*wet);
	ROUGHNESS = 1.0;
}
void light() {
	float sun = smoothstep(-0.17,0.62,dot(NORMAL,LIGHT));
	DIFFUSE_LIGHT += (vec3(0.157,0.148,0.161)+sun*vec3(0.72,0.73,0.74)*ATTENUATION)*LIGHT_COLOR*0.3183;
}
