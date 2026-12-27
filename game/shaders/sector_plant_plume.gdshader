shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
#include "toon.gdshaderinc"

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying float life;
varying float ash;
varying float range_to_vent;

// Every mouth emits independently. Only the billowed wisps face the camera.
// The sources, upward motion and easterly wind are fixed in world space.
void vertex() {
	ash = COLOR.g;
	float seed = COLOR.b;
	float t = fract(gt*mix(0.069,0.057,ash)+COLOR.r);
	life = t;
	float phase = 6.28318*seed+5.2*t;
	vec3 drift = vec3(mix(38.0,62.0,ash)*t*t,41.0*t-17.0*t*t,-3.5*t-mix(7.0,14.0,ash)*t*t);
	drift += vec3(sin(phase),0.65*cos(phase),sin(1.92*phase))*(2.0+3.0*t)*(1.0-0.71*ash);
	float radius = mix(8.6,2.35,ash)+t*mix(13.0,16.8,ash);
	range_to_vent = length((MODEL_MATRIX*vec4(VERTEX+drift,1.0)).xyz-cam_pos);
	VERTEX += drift+(INV_VIEW_MATRIX*vec4(UV*radius,0.0,0.0)).xyz;
}

void fragment() {
	vec2 st = UV*0.34+vec2(COLOR.b*8.0,life*0.38);
	vec4 turbulence = texture(grain,st);
	float density = 0.91-length(UV)+0.58*(turbulence.a-0.5)+0.24*(turbulence.g-0.5);
	float amount = smoothstep(0.01,0.33,density)*smoothstep(0.0,0.057,life)*(1.0-smoothstep(0.33,1.0,life));
	float rim = smoothstep(-0.36,0.73,UV.y-0.38*UV.x+0.32*turbulence.a);
	// Pale sulphurous vapour from the broad mouths, dense olive smoke
	// over the furnaces. Both pick up the same light as they disperse.
	vec3 steam = mix(vec3(0.456,0.531,0.308),vec3(0.956,0.947,0.634),rim);
	vec3 exhaust = mix(vec3(0.172,0.191,0.131),vec3(0.397,0.361,0.231),rim);
	vec3 day = mix(steam,exhaust,ash);
	day = mix(day,vec3(0.859,0.881,0.566),0.49*smoothstep(0.23,0.93,life));
	vec3 moon = mix(vec3(0.18,0.23,0.146),vec3(0.075,0.091,0.084),ash);
	ALBEDO = mix(day,moon+rim*vec3(0.056,0.071,0.064),night);
	// Fade density with distance. Fogging each overlapping puff would
	// turn a whole column the colour of the horizon and hide its source.
	float range_fade = 1.0-smoothstep(76.0,244.0,range_to_vent);
	ALPHA = amount*mix(0.49,0.81,ash)*(1.0-0.12*night)*range_fade*(1.0-0.41*wet);
}
