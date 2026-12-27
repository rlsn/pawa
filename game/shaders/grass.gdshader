shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "toon.gdshaderinc"
#include "height.gdshaderinc"
#include "meadow.gdshaderinc"
uniform bool understory = false;
uniform bool short_blades = false;
uniform sampler2D track_map : filter_linear, repeat_disable;
uniform vec2 track_origin;
// Nested patches of distant grass, curved blades and fine ground cover.
uniform float span = 96.0;
uniform vec3 pit = vec3(0.0);
varying vec3 vc; varying float spring_shadows;
void vertex() {
	vec2 cell = INSTANCE_CUSTOM.xy * span;
	vec2 c = cam_pos.xz;
	// Spend the near patch in front of the lens. Wrapping keeps the roots fixed.
	if (understory) c -= INV_VIEW_MATRIX[2].xz * (short_blades ? 4.8 : 7.2);
	vec2 w = c + mod(cell - c, span) - span * 0.5;
	float dist = distance(w, c);
	vec4 m = mapsample(w);
	float h = hsample(w);
	vec2 rise = vec2(hsample(w+vec2(2,0)), hsample(w+vec2(0,2))) - h;
	float slope = abs(rise.x)+abs(rise.y);
	float green = smoothstep(0.05, 0.14, m.g - max(m.r * 0.92, m.b));
	float dry = smoothstep(0.3, 0.4, m.r - m.b) * 0.35 * step(0.7, INSTANCE_CUSTOM.z);
	dry *= 1.0 - step(0.8, m.r) * step(m.g, 0.55);      // nothing grows on lava
	float s = max(green, dry) * step(6.5, m.a * 24.0) * step(1.6, h) * smoothstep(2.6, 1.6, slope);
	s *= smoothstep(span * 0.5, span * 0.36, dist) * (0.55 + INSTANCE_CUSTOM.z * 0.75) * step(0.3, vnoise(w * 0.12) + INSTANCE_CUSTOM.w * 0.35);
	s *= smoothstep(1.2, 5.0, length(vec3(w.x, h, w.y) - cam_pos)) * 0.82;
	s *= step(pit.z + 9.0, distance(w, pit.xy));
	s *= 1.0 - step(length(w), 127.0) * step(abs(h - 2.4), 0.02);      // nor on marble, see world/terrace.gd
	vec4 field = spring_field(w);
	float meadow = field.r;
	spring_shadows = meadow;
	float wave = 0.0;
	float lush = 0.0;
	float spread = s;
	if (meadow > 0.0) {
		// Tall and short swathes follow the same contour, stretched across the
		// breeze. Most variation comes from the group, not the individual tuft.
		vec2 p = mat2(vec2(0.82,-0.57),vec2(0.57,0.82)) * w;
		float bank = vnoise(p * vec2(0.105,0.177));
		float drift = vnoise(p * vec2(0.246,0.34) + bank*0.74);
		lush = smoothstep(0.33,0.68,bank*0.72 + drift*0.28);
		wave = sin(dot(w,vec2(0.32,0.19))-gt*1.8+bank*2.5);
		float height = short_blades ? (0.72+0.26*lush)*(0.92+INSTANCE_CUSTOM.z*0.16)
		                            : (0.39+0.72*lush)*(0.91+INSTANCE_CUSTOM.z*0.18);
		// The low tier stays continuous between the flowers and shrubs.
		height *= 1.0 - (short_blades ? 0.14 : 0.44)*smoothstep(0.06,0.54,field.b);
		height *= (1.0 - smoothstep(0.14,0.61,trail_edge(w,field.g))) * (1.0 - 0.92*field.a);
		height *= smoothstep(1.0,2.4,h)*smoothstep(5.2,6.9,m.a*24.0)*(1.0-smoothstep(1.3,2.5,slope));
		height *= 1.0-smoothstep(0.35*span,0.5*span,dist);
		// Ease only the blades almost touching the lens. Most of the foreground
		// is 1–3 m away and needs full coverage, even when looking downhill.
		float lens = length(vec3(w.x,h,w.y)-cam_pos);
		height *= smoothstep(0.24,short_blades ? 0.74 : 1.32,lens);
		// Keep the broad, distant geometry below the fine tips in close-ups.
		if (!understory) height *= mix(0.48,1.0,smoothstep(3.0,10.0,lens));
		vec2 track_uv = (w - track_origin) / vec2(textureSize(track_map,0));
		float edge = max(abs(track_uv.x-0.5),abs(track_uv.y-0.5));
		float pressed = textureLod(track_map,track_uv,0.0).r * (1.0 - smoothstep(0.40,0.50,edge));
		height *= 1.0 - 0.90 * pressed;
		s = mix(s,height*(understory ? 1.0 : 0.70),meadow);
		// Shorter tufts still cover the soil. Shrink the footprint only at
		// the boundary of the patch, on roads, or inside a combat warning.
		float width = (0.92+0.18*INSTANCE_CUSTOM.z) * smoothstep(0.0,0.30,height);
		spread = understory ? width*meadow : s;
	}
	if (understory) s *= meadow;
	float a = INSTANCE_CUSTOM.w * 6.283;
	vec3 v = VERTEX * vec3(spread,s,spread);
	// The established blade height applies to all three meadow layers.
	v.y *= mix(1.0, 1.5, meadow);
	v.xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * v.xz;
	if (understory) v.y += dot(rise*0.5,v.xz) * (1.0-UV.y*0.68);
	float up = UV.y;
	float wind = sin(gt * 2.0 + w.x * 0.21 + w.y * 0.17) * 0.16 + sin(gt * 4.3 + w.x) * 0.05;
	float bend = up*up*s*(short_blades ? 0.30 : 1.0);
	v.x += mix(wind,0.092+wave*0.128+wind*0.09,meadow)*bend;
	v.z += meadow*wave*0.08*bend;
	if (understory) v.xz += vec2(0.012,-0.016)*sin(a+gt*2.1+UV.x*9.0)*bend;
	vec2 away = w - hero_pos.xz; float hd = length(away);
	float push = (1.0 - smoothstep(0.3, 1.7, hd)) * step(abs(hero_pos.y - h), 2.0);
	// Part grass at the boots, not in a broad circle around the player.
	float foot = (1.0-smoothstep(0.18,1.08,hd)) * step(abs(hero_pos.y-h),2.0);
	push = mix(push,foot,meadow);
	v.xz += normalize(away + 0.001) * push * up * mix(0.7,(short_blades ? 0.18 : 0.39)*min(1.0,s*6.0),meadow);
	v.y *= 1.0 - push * mix(0.55,0.78,meadow);
	VERTEX = vec3(w.x, h, w.y) + v;
	NORMAL = vec3(0.0, 1.0, 0.0);
	vc = m.rgb * mix(0.66, 1.0 + INSTANCE_CUSTOM.z * 0.16, up);
	if (meadow > 0.0) {
		vec3 blade = pasture(w,field.b)*mix(vec3(0.94,0.958,0.99),vec3(1.022,1.01,0.975),lush);
		// A continuous cool base, with the sun tint shared by a whole patch.
		vec3 base = blade * vec3(0.87,0.91,0.94);
		vec3 tip = blade * vec3(1.086,1.073,1.012);
		tip += vec3(0.061,0.036,0.005) * lush * (1.0-field.b);
		tip += vec3(0.028,0.026,0.014) * smoothstep(-0.35,0.98,wave);
		tip *= (0.987+0.025*UV.x) * (short_blades ? 0.976 : 1.0);
		vc = mix(vc,mix(base,tip,up*up*(3.0-2.0*up)),meadow);
	}
}
void fragment() { ALBEDO = vc * (1.0 - wet * 0.25); NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); ROUGHNESS = 1.0; }
void light() { DIFFUSE_LIGHT += toon_light(NORMAL, LIGHT, mix(1.0,ATTENUATION,spring_shadows*0.83), LIGHT_COLOR); }
