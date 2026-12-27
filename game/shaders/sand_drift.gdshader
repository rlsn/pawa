shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
#include "toon.gdshaderinc"

// Low, translucent streamers on the lee side of the mesas. A strip follows
// the heightfield. Moving the two noise layers keeps the source at the rock.
uniform float strength = 0.0;
varying vec3 drift;
varying float fade;

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	float dist = distance(p,cam_pos);
	fade = smoothstep(14.0,47.0,dist)*(1.0-smoothstep(172.0,330.0,dist));
	drift = COLOR.rgb;
}
void fragment() {
	vec2 q = drift.xy;
	float along = q.x*5.6+drift.z*113.0;
	float time = gt*(0.36+0.25*drift.z);
	float billow = vnoise(vec2(along-time,q.y*3.2+drift.z*33.5));
	float wake = vnoise(vec2(along*2.16-time*2.5,q.y*7.8+billow*1.12));
	float feather = smoothstep(0.0,0.36,q.x)*(1.0-smoothstep(0.55,1.0,q.x));
	float lift = 0.16+q.x*0.16+0.21*billow+0.079*wake;
	float air = 1.0-smoothstep(0.0,0.20+0.29*billow,abs(q.y-lift));
	float veil = smoothstep(0.26,0.74,0.64*billow+0.36*wake);
	ALBEDO = mix(vec3(0.94,0.61,0.50),vec3(0.29,0.18,0.31),night);
	ALPHA = strength*feather*air*fade*(0.11+0.36*veil)*(1.0-0.74*wet);
}
