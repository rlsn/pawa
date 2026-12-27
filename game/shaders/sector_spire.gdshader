shader_type spatial;
render_mode specular_disabled;
#include "toon.gdshaderinc"
#include "prop_fade.gdshaderinc"
varying vec3 wp;
varying float root_hue;
varying flat float pearl;

void vertex() {
	wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	root_hue = hash21(MODEL_MATRIX[3].xz*0.3);
	pearl = step(3.5,UV.x)*(1.0-step(5.5,UV.x));
	show_range = prop_range(MODEL_MATRIX[3].xyz,INSTANCE_CUSTOM.x,vec2(0.0));
	// Landmark meshes have no per-instance range. When looking back from
	// another region the air can be clear past the CPU visibility limit.
	if (INSTANCE_CUSTOM.x<=2.0) {
		show_range.y = 1.0-smoothstep(312.0,377.0,distance(cam_pos,MODEL_MATRIX[3].xyz));
	}
}

// A handful of tapered seeds in the light-catching patches. The angular
// grid wraps an integral number of cells, including on the closing seam.
float pollen(vec2 uv, float mask) {
	vec2 tile = floor(uv);
	tile.x = mod(tile.x,36.0);
	float h = hash21(tile);
	vec2 p = fract(uv)-vec2(0.34+0.32*h,0.6-0.21*fract(h*24.1));
	p.x += p.y*(0.34-0.18*h);
	float shape = length(p*vec2(1.32+0.75*p.y,0.72));
	float edge = min(fwidth(shape),0.08);
	float size = 0.042+0.09*h;
	return (1.0-smoothstep(size-edge,size+edge+0.016,shape))*mask;
}

void fragment() {
	if (prop_hidden(FRAGCOORD.xy,show_range)) discard;
	vec3 normal = normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.0)).xyz);
	// Follow the long ribs in the mesh. A single wash and two much
	// narrower broken strokes turn with the light across each shoulder.
	vec3 col;
	vec3 glow = vec3(0.0);
	float sky = smoothstep(-0.26,0.79,normal.y);
	if (UV.x<1.5) {
		vec2 q = vec2(wp.x+0.58*wp.z,wp.z-0.22*wp.x);
		float sweep = vnoise(q*0.17+vec2(0.031,-0.047)*wp.y);
		float ink = vnoise(q*0.64+vec2(0.12,0.19)*wp.y+0.65*sweep);
		float foot = smoothstep(0.03,0.63,UV.y);
		float a = atan(UV2.y,UV2.x);
		float stem = smoothstep(0.6,0.94,length(UV2));
		float curl = sin(2.0*a+6.3*UV.y+1.19*root_hue);
		float flute = 5.0*a+0.71*curl+1.18*sin(6.3*UV.y+root_hue*2.3);
		float rib = 0.5+0.5*cos(flute);
		float blade = 0.5+0.5*cos(flute+0.31*sin(3.0*a+11.0*UV.y));
		float height = UV.y+(0.098+0.066*stem)*curl+0.075*blade+0.13*(sweep-0.5);
		// Blue-green pockets break up the long ribs. The bright sap pools
		// on upward-facing folds, with broad, quiet planes in between.
		float whorl = sin(3.0*a-17.2*UV.y+0.74*curl+2.41*ink);
		float cross_fold = sin(7.0*a+13.7*UV.y+0.64*whorl);
		float pocket = smoothstep(0.36,0.61,0.68*whorl+0.32*cross_fold);
		float film = UV.x*0.61+0.09*(root_hue-0.5)+0.13*(sweep-0.5)+0.061*(ink-0.5);
		film += (0.087*pocket+0.053*whorl)*(0.34+0.66*stem)-0.011;
		float light = film+0.066*sky+0.169*foot+0.082*(rib-0.5);
		// Sulphur collects on the growing tips above darker bottle-green ribs.
		// The tips of each panel meet along the spiral instead of a ring.
		vec3 slate = mix(vec3(0.247,0.304,0.335),vec3(0.143,0.401,0.343),smoothstep(0.11,0.51,light));
		vec3 jade = mix(vec3(0.202,0.465,0.295),vec3(0.386,0.645,0.182),smoothstep(0.48,0.817,light));
		float coat = 0.65*smoothstep(0.347,0.659,light)+0.35*smoothstep(0.48,0.52,light);
		col = mix(slate,jade,coat);
		float panel = height+0.44*light-0.10*(1.0-blade);
		float crest = smoothstep(0.65,1.24,panel);
		col += vec3(0.131,0.088,-0.048)*crest*(0.55+0.45*sky);
		col = mix(col,vec3(0.17,0.313,0.301),0.77*(1.0-smoothstep(0.17,0.62,panel)));
		col += vec3(0.055,0.071,0.046)*(smoothstep(0.501,0.527,panel)-0.5);
		col += vec3(0.057,0.058,0.012)*(smoothstep(0.875,0.91,panel)-0.5);
		float turn = smoothstep(0.19,0.84,sin(3.0*a+14.0*UV.y+0.49*curl));
		float veil = (0.32+0.68*turn)*smoothstep(0.19,0.64,light);
		float vein = smoothstep(0.966,0.998,blade)*veil*(0.37+0.63*pocket);
		float shoulder = smoothstep(0.62,0.70,blade)*smoothstep(0.42,0.73,ink);
		col += vec3(0.144,0.114,0.043)*vein+vec3(0.041,0.037,0.014)*shoulder;
		float stroke = vnoise(q*2.9+vec2(0.26,0.48)*wp.y+0.75*ink);
		float fold = whorl+0.31*cross_fold+0.54*(stroke-0.5);
		float glaze = smoothstep(0.59,0.73,fold)*smoothstep(0.08,0.55,UV.y)*(0.36+0.64*stem);
		col += vec3(0.062,0.061,0.036)*(smoothstep(0.415,0.63,stroke)-0.5)*(0.37+0.63*ink);
		col += mix(vec3(0.019,0.065,0.093),vec3(0.118,0.076,-0.048),smoothstep(0.39,0.87,light))*glaze;
		float sap = smoothstep(0.58,0.83,light)*smoothstep(0.28,0.88,ink+0.15*sky);
		col = mix(col,vec3(0.748,0.851,0.198),sap*(0.14+0.33*glaze));
		float seam = cos(7.0*a+3.11*UV.y+0.47*whorl);
		float fleck = smoothstep(0.969,0.999,seam)*smoothstep(0.22,0.59,fold)*turn;
		col += vec3(0.127,0.136,0.089)*fleck;
		// Pairs of narrow broken strokes trail off the mint shoulders.
		float line = sin(6.0*a+2.71*UV.y+1.2*whorl+0.25*ink);
		float trace = 1.0-smoothstep(0.012,0.084,abs(line-0.58));
		float trail = 1.0-smoothstep(0.011,0.046,abs(line-0.31));
		float fringe = smoothstep(0.33,0.81,0.72*curl+0.41*cross_fold)*smoothstep(0.12,0.68,UV.y);
		col += vec3(0.102,0.149,0.089)*(trace+trail*0.65)*fringe;
		vec2 seed_uv = vec2(36.0*(a/6.283185+0.5)+0.81*curl+0.42*whorl,38.0*UV.y+0.54*cross_fold);
		float mask = smoothstep(0.47,0.84,light+0.39*fold-0.15)*smoothstep(0.29,0.61,ink);
		float seed = pollen(seed_uv,mask*stem)*(1.0-smoothstep(0.131,0.47,fwidth(UV.y)*38.0));
		col = mix(col,vec3(0.89,0.941,0.394),0.8*seed);
		glow = col*(0.012+0.124*crest*night)+vec3(0.103,0.129,0.018)*(vein+seed*2.0+sap*0.49)*night;
	} else if (UV.x<3.5) {
		float tip = smoothstep(0.02,0.77,UV.y+0.28*(UV.x-2.63));
		col = mix(vec3(0.373,0.478,0.204),vec3(0.991,0.746,0.165),tip);
		col = mix(col,vec3(1.0,0.931,0.698),smoothstep(0.68,1.0,UV.y));
		glow = col*(0.09+0.22*night)*tip;
	} else if (UV.x<5.5) {
		// Apricot flesh in a coral skin. The crescent is painted in the
		// cap's tangent frame so the internal grain moves with the bud.
		float ripe = UV.x-4.0;
		float face = clamp(dot(NORMAL,VIEW),0.0,1.0);
		float blush = smoothstep(-0.65,0.83,normal.y+0.25*face+0.24*UV.y);
		vec3 pink = mix(vec3(0.723,0.308,0.388),vec3(1.0,0.736,0.616),blush);
		vec3 violet = mix(vec3(0.358,0.194,0.437),vec3(0.756,0.526,0.739),blush);
		col = mix(violet,pink,ripe);
		vec2 p = UV2+vec2(0.08,0.12);
		float core = length(p);
		float curl = core+0.072*sin(p.x*6.0+p.y*3.0)+0.032*sin(11.0*p.y);
		float arc = 1.0-smoothstep(0.011,0.087,abs(curl-0.55));
		col += vec3(0.104,0.102,0.065)*(1.0-smoothstep(0.12,0.83,core)+arc*blush);
		vec3 highlight = normalize(VIEW+vec3(-0.35,0.5,0.0));
		float spark = smoothstep(0.986,0.997,dot(NORMAL,highlight));
		col = mix(col,vec3(1.0,0.926,0.816),0.67*spark);
		glow = col*(0.124+0.046*ripe+night*(0.27+0.118*ripe+0.049*sin(1.4*gt+wp.y)));
	} else if (UV.x<6.5) {
		float tip = smoothstep(0.16,0.91,UV.y);
		col = mix(vec3(0.203,0.398,0.277),vec3(0.544,0.288,0.372),tip);
		col = mix(col,vec3(0.797,0.451,0.377),smoothstep(0.62,0.94,UV.y)*(0.66+UV.x-6.0));
		glow = col*tip*(0.06+night*0.13);
	} else {
		float x = UV.x-8.0;
		float t = smoothstep(0.15,1.0,UV.y-0.18*abs(x));
		float fold = sin(x*6.0-UV.y*3.97);
		col = mix(vec3(0.159,0.322,0.295),vec3(0.411,0.617,0.213),t);
		col += vec3(0.034,0.057,0.027)*fold;
		col += vec3(0.066,0.078,0.046)*smoothstep(0.81,0.87,abs(x))*t;
		col += vec3(0.073,0.059,0.018)*smoothstep(-0.04,0.06,x)*t;
		col += vec3(0.096,0.087,0.041)*(1.0-smoothstep(0.0,0.061,abs(x)))*t;
		col += vec3(0.187,0.076,-0.032)*smoothstep(0.72,1.0,t);
	}
	ALBEDO = col*(1.0-0.09*wet);
	EMISSION = glow;
	ROUGHNESS = 1.0;
}

void light() {
	float l = dot(NORMAL,LIGHT);
	// A small shelf between two broad ramps reads as a painted plane,
	// with cool scattered light on the unlit side.
	float lit = 0.365*smoothstep(-0.125,0.088,l)+0.339*smoothstep(0.14,0.89,l);
	vec3 bounce = vec3(0.141,0.213,0.25)*(1.0-0.79*lit);
	vec3 tone = bounce+lit*vec3(1.04,0.967,0.844)*mix(0.11,1.0,ATTENUATION);
	vec3 soft = vec3(0.311,0.234,0.235)+0.34*smoothstep(-0.54,0.84,l)*mix(0.46,1.0,ATTENUATION);
	DIFFUSE_LIGHT += mix(tone,soft,pearl)*LIGHT_COLOR*0.3183;
}
