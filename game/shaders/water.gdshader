shader_type spatial;
render_mode specular_disabled, cull_disabled, depth_draw_always;
#include "toon.gdshaderinc"
#include "height.gdshaderinc"
#include "springs.gdshaderinc"
varying vec3 wp;
varying float waterline;
uniform vec4 spell = vec4(0.0);              // somebody else's sky in it, see world/terrace.gd: its colour, and how much
uniform vec3 pit = vec3(0.0, 0.0, -1.0);      // x, z, radius of the way down: no sea in there
uniform sampler2D geology : filter_linear_mipmap, repeat_disable;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	waterline = (sin(wp.x * 0.09 + gt * 0.9) + cos(wp.z * 0.11 + gt * 0.7)) * 0.12;
	VERTEX.y += waterline;
}
float web(vec2 p) {
	vec2 i = floor(p), f = fract(p); float d1 = 9.0, d2 = 9.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y)); float h = hash21(i + g);
		vec2 o = 0.5 + 0.42 * sin(gt * 0.6 + 6.28 * vec2(h, fract(h * 13.7)));
		float d = length(g + o - f); if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) d2 = d;
	}
	return smoothstep(0.09, 0.02, d2 - d1);
}
void fragment() {
	if (distance(wp.xz, pit.xy) < pit.z) discard;
	vec4 habitat = surface_weights(wp.xz);
	vec3 regions_here = habitat.rgb;
	float zen = regions_here.r>0.0 ? zen_mask(wp.xz).r : 0.0;
	// The outer island reaches past the old deep-water cut-off. Follow
	// the actual bank here so the foam doesn't stop on a square boundary.
	bool inside = max(abs(wp.x), abs(wp.z)) < (regions_here.b+habitat.a+zen>0.0 ? 1278.0 : 1020.0);
	float depth = inside ? -hsample(wp.xz) : 26.0;
	vec3 bed = inside ? mapsample(wp.xz).rgb : vec3(0.1, 0.3, 0.4);
	float tox = inside ? smoothstep(0.02, -0.06, bed.b - 0.45 * bed.g) : 0.0;
	float seep = inside ? textureLod(geology,((wp.xz+1280.0)*0.25+0.5)/vec2(textureSize(geology,0)),2.72).g : 0.0;
	vec3 shallow = mix(vec3(0.20, 0.72, 0.74), vec3(0.45, 0.72, 0.10), tox);
	vec3 deep = mix(vec3(0.03, 0.22, 0.47), vec3(0.16, 0.30, 0.03), tox);
	float t = clamp(depth / 9.0, 0.0, 1.0);
	vec3 col = mix(shallow, deep, sqrt(t));
	float dist = length(wp - cam_pos);
	float w = 0.0;
	if (dist < 220.0 && regions_here.b < 0.99 && zen<0.99) {
		w = web(wp.xz * 0.16 + sin(gt * 0.2)) * (1.0 - smoothstep(120.0, 220.0, dist));
		w *= 1.0-smoothstep(0.0,0.99,max(regions_here.b,zen));
	}
	float lake = coverage(regions_here);
	vec3 lagoon = mix(vec3(0.30,0.68,0.65),vec3(0.12,0.43,0.54),sqrt(t));
	lagoon = mix(lagoon,mix(vec3(0.23,0.54,0.50),vec3(0.095,0.31,0.37),sqrt(t)),regions_here.g);
	float surf = 0.0;
	if (regions_here.b > 0.0) {
		// Fixed sand bars below the moving surface. Measure the tide from
		// the displaced mesh, so the foam meets the beach at low water too.
		float h = max(depth+waterline,0.0);
		vec2 p = mat2(vec2(0.86,-0.51),vec2(0.51,0.86))*wp.xz;
		float shelf = vnoise(p*vec2(0.038,0.084));
		float swell = vnoise(p*vec2(0.14,0.23)+vec2(gt*0.044,-gt*0.081));
		float drop = h+(shelf-0.5)*3.6+(swell-0.5)*0.71;
		vec3 sea = mix(vec3(0.51,0.81,0.69),vec3(0.116,0.566,0.541),smoothstep(0.04,3.4,h));
		sea = mix(sea,vec3(0.038,0.323,0.522),smoothstep(1.3,11.5,drop));
		sea = mix(sea,vec3(0.036,0.233,0.459),smoothstep(9.0,22.0,drop));
		sea += vec3(0.048,0.106,0.064)*(shelf-0.5) + vec3(0.063,0.067,0.054)*(swell-0.5);
		float ripple = swell;
		if (dist<108.0) {
			// Cross two differently oriented wave trains. Only their short,
			// broken intersections catch light. Fade them before the horizon.
			float near_wave = 1.0-smoothstep(28.0,108.0,dist);
			float a = vnoise(p*vec2(0.63,1.28)+vec2(gt*0.13,1.8*swell-gt*0.43));
			float b = vnoise(wp.zx*vec2(0.76,1.15)+vec2(a-gt*0.21,swell+gt*0.29));
			ripple = mix(swell,0.54*a+0.46*b,near_wave);
			float cap = vnoise(p*vec2(0.94,3.35)+vec2(gt*0.15+ripple,swell*2.8-gt*0.63));
			float glint = smoothstep(0.706,0.85,ripple*0.46+cap*0.54)*smoothstep(0.24,0.69,swell);
			float refract_band = 1.0-smoothstep(0.021,0.104,abs(ripple-0.56));
			float shoal = 1.0-smoothstep(0.4,4.6,h);
			sea += near_wave*(vec3(0.047,0.077,0.070)*(ripple-0.49)
					+ vec3(0.11,0.08,0.059)*shoal*refract_band
					+ vec3(0.51,0.47,0.39)*glint*(1.0-night)*(1.0-wet));
		}
		// Deepen the water below a cliff, leaving bright shallows on beaches.
		float bank = fwidth(depth)/max(length(fwidth(wp.xz)),0.001);
		sea *= 1.0-0.21*smoothstep(0.39,1.45,bank)*(1.0-smoothstep(0.18,4.9,h));
		// A thin lace at the contact line and a second, broken incoming crest.
		float crest = 0.71 + 0.30*sin(gt*1.16+swell*4.0) + 0.38*(ripple-0.5);
		float lace = 1.0-smoothstep(0.035,0.11+0.24*ripple,h);
		float breaker = (1.0-smoothstep(0.025,0.157,abs(h-crest)))*smoothstep(0.32,0.72,ripple);
		surf = max(lace*0.83,breaker*0.67);
		lagoon = mix(lagoon,sea,regions_here.b);
	}
	col = mix(col,lagoon,lake);
	col = mix(col, vec3(0.8, 1.0, 1.0), w * mix(0.28,0.075,lake));
	// Cool pools make a dark break between the flowering shelves. Short,
	// broken reflections drift parallel to the banks in shallow water.
	if (zen>0.0) {
		float h = max(0.0,depth+waterline);
		float lull = vnoise(wp.xz*vec2(0.17,0.37)+gt*0.032);
		float glint = vnoise(wp.xz*vec2(0.91,4.85)+vec2(gt*0.24,lull*2.0-gt*0.34));
		vec3 pond = mix(vec3(0.166,0.469,0.460),vec3(0.061,0.177,0.286),smoothstep(0.0,3.8,h+0.82*lull));
		float edge = 1.0-smoothstep(0.1,1.35,h);
		float seam = 1.0-smoothstep(0.04,0.40,h);
		pond = mix(pond,vec3(0.356,0.184,0.294),edge*smoothstep(0.27,0.71,lull)*0.68);
		pond = mix(pond,vec3(0.127,0.126,0.208),seam*0.62);
		float flicker = smoothstep(0.714,0.86,glint)*smoothstep(0.24,0.78,lull);
		pond += vec3(0.44,0.42,0.37)*flicker*(1.0-wet)*(1.0-night)*(1.0-smoothstep(22.0,78.0,dist));
		col = mix(col,pond,zen);
	}
	// Still, dusty reflections in the lee of the red sandstone bluffs.
	if (habitat.a>0.0) {
		float salt = vnoise(wp.xz*vec2(0.11,0.84)+gt*0.064);
		vec3 pool = mix(vec3(0.49,0.34,0.32),vec3(0.12,0.215,0.248),sqrt(t));
		pool += vec3(0.26,0.18,0.145)*smoothstep(0.64,0.95,salt)*(1.0-night);
		col = mix(col,pool,habitat.a);
	}
	if (seep>0.0) {
		float h = max(depth+waterline,0.0);
		float tide = vnoise(wp.xz*vec2(0.128,0.21)+gt*0.028);
		float slip = vnoise(wp.xz*vec2(0.25,1.35)+vec2(gt*0.091,2.05*tide-gt*0.16));
		float skin = 0.55*tide+0.31*slip+0.14*vnoise(wp.xz*vec2(1.06,5.3)+1.6*slip);
		vec3 slick = mix(vec3(0.087,0.176,0.145),vec3(0.325,0.489,0.163),smoothstep(0.19,0.61,skin));
		float rim = 1.0-smoothstep(0.002,0.035,abs(skin-0.46));
		slick += vec3(0.162,0.084,0.123)*rim;
		slick = mix(slick,vec3(0.645,0.747,0.118),smoothstep(0.584,0.727,skin));
		float scum = 1.0-smoothstep(0.033,0.34,h+0.41*(slip-0.44));
		slick = mix(slick,vec3(0.748,0.838,0.219),scum*(0.267+0.58*slip));
		slick = mix(slick,vec3(0.084,0.202,0.151),smoothstep(0.76,6.0,h));
		col = mix(col,slick*(0.781+0.31*night*scum),seep);
	}
	if (spell.a > 0.001) {
		vec2 g = wp.xz * 0.9 + vec2(gt * 0.5, gt * 0.3); float gl = pow(vnoise(g) * vnoise(g * 1.7 - gt * 0.6), 3.0) * 7.0 * (1.0 - smoothstep(60.0, 420.0, dist));
		col = mix(col, spell.rgb * mix(0.55, 1.05, smoothstep(20.0, 320.0, dist)) + vec3(1.0, 0.75, 0.42) * (gl + w * 0.18), spell.a * 0.85);
	}
	float fringe = depth + waterline - 0.42 - 0.28 * sin(gt * 1.3 + vnoise(wp.xz * 0.35) * 7.0);
	float feather = clamp(0.65*fwidth(fringe),0.046,0.52);
	float foam = 1.0-smoothstep(-feather,feather,fringe);
	foam = mix(foam,surf,regions_here.b);
	foam = mix(foam,0.12*(1.0-smoothstep(0.01,0.078,depth+waterline)),zen);
	foam *= 1.0-0.94*seep;
	col = mix(col, vec3(0.95, 1.0, 1.0), foam * (0.8-0.58*habitat.a));
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 sky_reflection = mix(vec3(0.62,0.80,0.95),vec3(0.789,0.811,0.394),seep);
	ALBEDO = mix(col, sky_reflection, fr * (0.45-0.16*regions_here.b-0.21*zen) * (1.0-0.51*seep) * (1.0 - night));
	EMISSION = col * (0.06 + mix(tox*0.35,0.089+0.133*night,seep));
	ALPHA = clamp(0.55 + t * 0.6 + foam + fr * 0.4 + seep*0.31, 0.0, 0.96);
	ROUGHNESS = 1.0;
}
void light() { DIFFUSE_LIGHT += (0.35 + 0.65 * smoothstep(0.0, 0.4, dot(NORMAL, LIGHT))) * (0.4 + 0.6 * ATTENUATION) * LIGHT_COLOR * 0.3183; }
