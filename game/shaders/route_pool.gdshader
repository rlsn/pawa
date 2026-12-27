shader_type spatial;
render_mode specular_disabled, depth_draw_always;
#include "toon.gdshaderinc"
#include "height.gdshaderinc"
uniform vec2 center;
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment() {
	vec2 p = wp.xz-center;
	float z = clamp(p.y,-29.0,29.0);
	float bend = 3.28*sin(0.145*z)+1.93*sin(0.24*z+0.83);
	float width = 4.22+0.92*sin(z*0.23-0.70)+0.64*sin(0.39*z);
	float depth = wp.y-hsample(wp.xz);
	if (length(p-vec2(bend,z))>width+1.5 || depth<=0.0) discard;
	float swirl = vnoise(0.61*p+gt*vec2(0.043,0.09));
	vec2 current = vec2(p.x-bend,p.y-gt*0.32);
	float ripple = vnoise(vec2(1.14,7.31)*current+swirl*2.3);
	float crest = vnoise(p*vec2(3.44,15.7)+ripple*0.74+vec2(0.18,-2.67)*gt);
	float skim = (ripple-0.5)*0.14+(crest-0.5)*0.05;
	float sky = pow(1.0-clamp(dot(NORMAL,VIEW)+skim,0.0,1.0),3.1);
	// Sand shows through the shallows. A cool, sky-coloured channel
	// follows the deepest part of each bend, broken by short sun glints.
	float deep = smoothstep(0.05,0.53,depth+0.089*(swirl-0.5));
	vec3 water = mix(vec3(0.698,0.461,0.232),vec3(0.087,0.413,0.439),deep);
	ALBEDO = mix(water,vec3(0.598,0.815,0.882),0.07+sky*0.46+0.12*(swirl-0.5));
	ALBEDO *= 0.98+skim*0.78;
	float stripe = 1.0-smoothstep(0.013,0.12,abs(0.74-ripple));
	float glint = stripe*smoothstep(0.50,0.89,crest)*smoothstep(0.18,0.74,swirl);
	float line = (1.0-smoothstep(0.01,0.046+fwidth(depth),abs(depth-0.072+0.033*swirl)))*smoothstep(0.49,0.66,ripple);
	EMISSION = vec3(0.96,0.873,0.702)*(0.09*sky+0.68*glint+0.24*line)*(1.0-night)*(1.0-wet);
	ALPHA = smoothstep(0.0,0.094,depth)*(0.64+0.20*sky+0.093*swirl);
}
void light() { DIFFUSE_LIGHT += toon_light(NORMAL,LIGHT,ATTENUATION,LIGHT_COLOR); }
