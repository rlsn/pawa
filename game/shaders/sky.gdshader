shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
#include "toon.gdshaderinc"
uniform vec3 sun_dir = vec3(0.4, 0.6, 0.3);
uniform vec3 top_col : source_color = vec3(0.2, 0.5, 0.9);
uniform vec3 hor_col : source_color = vec3(0.7, 0.85, 1.0);
uniform vec3 sun_col : source_color = vec3(1.0, 0.9, 0.7);
uniform float cover = 0.4;
uniform float arid = 0.0;
uniform float basin_day = 0.0;
uniform float route_dust = 0.0;
uniform vec2 habitats = vec2(0.0); // forest and island weights at the camera
uniform float zen = 0.0;
uniform float sulphur = 0.0;
uniform vec3 marine_haze : source_color = vec3(0.6,0.8,0.9);
// weather: a rainbow, a red moon, lost packets, lightning
uniform float bow = 0.0;
uniform float moon = 0.0;
uniform float glitch = 0.0;
uniform float gloom = 0.0;     // how much of the weather's colour the clouds take on
uniform float flash = 0.0;
varying vec3 dir;
void vertex() { dir = VERTEX; }
float fbm(vec2 p) { return vnoise(p) * 0.55 + vnoise(p * 2.1 + 7.0) * 0.28 + vnoise(p * 4.3 + 3.0) * 0.17; }

// Project onto a shallow dome so clouds keep their height near the horizon.
// Two offset caps per cell share a flat underside. The second field samples
// towards the sun for a soft, bright shoulder above each blue-grey base.
vec3 cumulus(vec3 sky, vec3 d) {
	if (d.y <= 0.023) return sky; // zero opacity below the cloud bank
	vec2 p = d.xz * (3.95 / (d.y + 0.78)) + vec2(0.007,0.002) * gt;
	float billow = vnoise(p * 4.4);
	p += 0.14 * (vec2(billow, vnoise(p * 3.3 + 1.2)) - 0.5);
	float edge = (vnoise(p * 12.5) - 0.5) * 0.051 + (billow - 0.5) * 0.072;
	vec2 down = d.xz;
	vec2 light_dir = down * 0.13 + sun_dir.xz * 0.075;
	vec2 cell = floor(p);
	vec2 density = vec2(-1.0);
	for (int j=-1; j<=1; j++) for (int i=-1; i<=1; i++) {
		vec2 grid = cell + vec2(float(i),float(j));
		vec3 seed = fract(grid.xyx * vec3(0.123,0.317,0.153) + 0.45);
		seed += dot(seed,seed.yzx+31.42);
		seed = fract((seed.xxy+seed.yzz)*seed.zyx);
		vec2 q = p - grid - 0.5 - (seed.xy - 0.5) * 0.64;
		float radius = clamp(0.06 + 0.43 * seed.z + (cover - 0.46) * 1.11 + 0.065*habitats.y,-0.12,0.66);
		vec2 lower = q + down * (0.96 * max(0.0,dot(q,down)));
		vec2 side = q - (vec2(-down.y,down.x)*sign(seed.x-0.5) + down*0.10)*radius*0.85;
		vec2 dome = radius - vec2(length(lower),length(lower-light_dir));
		vec2 wing = radius*0.59 - vec2(length(side),length(side-light_dir*0.73));
		density = max(density,max(dome,wing));
	}
	float opacity = smoothstep(0.003,0.021,density.x+edge) * smoothstep(0.023,0.18,d.y);
	float shade = smoothstep(-0.031,0.106,density.y-density.x+edge*0.72);
	float rim = 1.0-smoothstep(-0.046,0.017,density.y+edge);
	vec3 bright = mix(vec3(0.99,0.99,1.0),sun_col,0.26) + rim*0.045;
	vec3 base = mix(hor_col,top_col,0.36) * vec3(0.92,0.95,1.02);
	vec3 cloud = mix(bright,base,shade*0.69) * mix(1.0,0.16,night);
	if (sulphur>0.0) {
		float light = 0.51*shade+0.28*(1.0-smoothstep(0.06,0.37,d.y))+0.07*billow;
		vec3 sulphate = mix(vec3(1.0,0.958,0.726),vec3(0.514,0.556,0.365),light);
		sulphate += vec3(0.09,0.061,0.014)*rim;
		cloud = mix(cloud,sulphate,sulphur*(1.0-night)*0.96);
	}
	cloud = mix(cloud,mix(top_col,hor_col,0.85-0.46*shade),gloom);
	return mix(sky,cloud,opacity*0.95);
}

// A pale orbital limb over the basin. Work on the celestial sphere so
// its apparent diameter stays fixed all the way across the horizon.
vec3 mineral_moon(vec3 sky, vec3 d, vec3 axis, float radius) {
	vec3 delta = (d-normalize(axis))/radius;
	float r = length(delta);
	if (r>1.30) return sky;
	float lit = clamp(0.46+dot(delta,vec3(-0.44,0.48,0.26)),0.0,1.0);
	float edge = 1.0-smoothstep(0.0,0.014,abs(r-0.99));
	float haze = 1.0-smoothstep(0.0,0.23,abs(r-1.0));
	float disc = 1.0-smoothstep(0.989,1.003,r);
	float shading = sqrt(max(0.0,1.0-r*r));
	float band = fbm(vec2(delta.x+0.16*delta.z,delta.y+delta.x*0.34)*vec2(2.1,12.5));
	vec3 pearl = mix(vec3(0.38,0.57,0.635),vec3(0.99,0.88,0.76),lit+0.15*(band-0.5)-0.24*shading);
	vec3 limb = vec3(1.0,0.95,0.84)*lit;
	return mix(sky,pearl*(1.0-0.65*night),disc*(0.44+0.26*lit))+limb*(0.30*edge+0.145*haze);
}
vec3 dust_sky(vec3 d, vec3 sky) {
	if (d.y <= -0.016) return marine_haze;
	float y = max(d.y,0.0);
	float light = (1.0-night)*smoothstep(0.0,0.72,sun_dir.y);
	vec3 horizon = mix(vec3(0.175,0.116,0.195),vec3(1.0,0.848,0.757),1.0-night);
	vec3 top = mix(vec3(0.053,0.10,0.18),vec3(0.152,0.585,0.655),light);
	top = mix(top,vec3(0.112,0.467,0.809),route_dust*light);
	horizon = mix(horizon,vec3(0.98,0.761,0.604),route_dust*(1.0-night));
	vec3 c = mix(horizon,top,smoothstep(-0.105,0.62,y));
	// The low apricot band stays below the pale shoulders of the clouds.
	vec3 clear = mix(horizon,vec3(0.55,0.847,0.949),smoothstep(-0.04,0.155,y));
	clear = mix(clear,top,smoothstep(0.06,0.55,y));
	c = mix(c,clear,route_dust*light);
	c = mix(c,sky,0.15+0.60*night);
	// Cool air against the iron ground. Keep the lower edge of the sky
	// continuous with the horizon colour used by the distant rock faces.
	vec3 jade = mix(vec3(0.72,0.895,0.857),vec3(0.22,0.775,0.715),smoothstep(0.0,0.32,y));
	jade = mix(jade,vec3(0.095,0.486,0.599),smoothstep(0.22,0.93,y));
	c = mix(c,jade,basin_day*0.90);
	float glare = max(0.0,dot(sun_dir,d));
	c += vec3(0.79,0.50,0.27)*(0.31*pow(glare,6.0)+0.76*pow(glare,65.0))*(1.0-night);
	vec3 orbital = mineral_moon(c,d,vec3(-0.52,0.268,-0.81),0.285);
	orbital = mineral_moon(orbital,d,vec3(-0.101,0.143,-0.99),0.071);
	orbital = mineral_moon(orbital,d,vec3(0.52,0.18,0.85),0.137);
	c = mix(c,orbital,smoothstep(0.035,0.32,y)*(1.0-0.83*route_dust*light));
	// Long cirrus and wind-torn cream banks cross in front of the moons.
	vec2 q = d.xz/(y+0.22)+vec2(0.004,0.001)*gt;
	float wisps = fbm(q*vec2(1.27,3.76));
	float billow = fbm(q*2.0+0.26*wisps)+0.12*(wisps-0.5);
	float density = smoothstep(0.42,0.64,billow+0.37*(cover-0.46));
	vec3 vapour = mix(vec3(1.0,0.966,0.862),vec3(0.807,0.731,0.717),smoothstep(0.58,0.86,billow));
	// Break long cloud banks into a pale sunlit rim and a cool underside.
	float filament = fbm(q*vec2(3.1,14.6)+wisps*1.77);
	float wisp = smoothstep(0.565,0.725,filament+0.13*(billow-0.51));
	float edge_light = smoothstep(0.41,0.61,billow+0.13*filament)*(1.0-density);
	vapour += vec3(0.18,0.12,0.051)*edge_light;
	float cloud = min(0.90,density*0.66+edge_light*0.31+wisp*0.36);
	c = mix(c,vapour*(1.0-0.855*night),cloud*smoothstep(0.032,0.21,y)*(1.0-0.72*route_dust*light));
	if (route_dust*light>0.0 && y>0.02) {
		vec3 layers = normalize(d*vec3(0.91,1.45,0.91)+vec3(0.031,0.083,0.021)*(filament-0.5));
		vec3 banks = cumulus(c,layers);
		float bank = smoothstep(0.32,0.63,billow+0.09*wisps);
		c = mix(c,banks,route_dust*light*(0.38+0.60*bank));
	}
	if (basin_day>0.0 && y>0.02) {
		vec3 banks = normalize(d*vec3(0.91,1.32,0.91)+vec3(0.042,0.096,0.026)*(wisps-0.5));
		c = mix(c,cumulus(c,banks),0.83*basin_day);
	}
	c += vec3(0.143,0.104,0.06)*smoothstep(0.0,0.094,y)*(1.0-smoothstep(0.086,0.31,y))*light*(1.0-0.8*basin_day);
	return mix(marine_haze,c,smoothstep(-0.016,0.124,d.y));
}

void fragment() {
	vec3 d = normalize(dir);
	if (glitch > 0.02) {
		float row = floor(d.y * 34.0), tk = floor(gt * 7.0), h = hash21(vec2(row, tk));
		float a = step(1.0 - glitch * 0.22, h) * (hash21(vec2(tk, row)) - 0.5) * 0.9; d.xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * d.xz;
	}
	float y = max(d.y, 0.0);
	vec3 c = mix(hor_col, top_col, pow(y, 0.48));
	float regional = clamp(habitats.x+habitats.y+zen,0.0,1.0);
	float day = (1.0-night)*(1.0-gloom)*smoothstep(0.08,0.65,sun_dir.y);
	vec3 air = mix(vec3(0.68,0.85,0.85),vec3(0.78,0.93,0.94),habitats.y);
	vec3 zenith = mix(vec3(0.19,0.58,0.79),vec3(0.19,0.70,0.87),habitats.y);
	c = mix(c,mix(air,zenith,smoothstep(0.0,0.56,y)),regional*day*0.51);
	// Turquoise horizon under deeper blue, with an ivory veil toward the sun.
	vec3 salt_air = mix(vec3(0.79,0.93,0.93),vec3(0.27,0.754,0.884),smoothstep(0.0,0.29,y));
	salt_air = mix(salt_air,vec3(0.095,0.445,0.824),smoothstep(0.09,0.82,y));
	c = mix(c,salt_air,habitats.y*day*0.83);
	vec3 spring_sky = mix(vec3(0.84,0.901,0.938),vec3(0.31,0.724,0.819),smoothstep(0.0,0.38,y));
	c = mix(c,mix(spring_sky,vec3(0.153,0.49,0.738),smoothstep(0.35,0.92,y)),zen*day*0.78);
	float s = max(dot(d, sun_dir), 0.0);
	c += sun_col * (pow(s, 6.0) * 0.18 + pow(s, 60.0) * 0.35) * (1.0 - night);
	c = mix(c, sun_col * 1.35, smoothstep(0.9985, 0.9989, s));
	// moon
	float mo = dot(d, normalize(vec3(-sun_dir.x, abs(sun_dir.y) + 0.35, -sun_dir.z)));
	float md = smoothstep(0.9982, 0.9985, mo) * (1.0 - smoothstep(0.9984, 0.9988, dot(d, normalize(vec3(-sun_dir.x + 0.05, abs(sun_dir.y) + 0.38, -sun_dir.z)))) * 0.85);
	c = mix(c, vec3(0.95, 0.95, 1.0), md * night);
	// stars
	vec2 sp = d.xz / (0.35 + y) * 60.0; float st = hash21(floor(sp));
	vec2 sf = fract(sp) - 0.5;
	c += step(0.965, st) * smoothstep(0.12, 0.0, length(sf)) * night * (0.6 + 0.4 * sin(gt * 3.0 + st * 90.0)) * smoothstep(0.02, 0.25, y);
	// painterly clouds
	vec3 clear_sky = c;
	if (d.y > 0.02 && regional < 1.0) {
		vec2 cp = d.xz / (d.y + 0.18) * 1.5 + gt * 0.006;
		float n = fbm(cp * 1.4);
		float cl = smoothstep(1.0 - cover, 1.0 - cover + 0.07, n) * smoothstep(0.02, 0.16, d.y);
		float lit = smoothstep(1.0 - cover, 1.0 - cover + 0.32, fbm(cp * 1.4 + sun_dir.xz * 0.18));
		vec3 cc = mix(mix(vec3(1.0), sun_col, 0.35), hor_col * 0.72, lit * 0.8) * mix(1.0, 0.16, night);
		cc = mix(cc, mix(top_col, hor_col, 0.35 + 0.5 * (1.0 - lit)) * 1.12, gloom);
		c = mix(c, cc, cl * 0.92);
	}
	if (d.y > 0.02 && regional > 0.0) c = mix(c,cumulus(clear_sky,d),regional);
	c = mix(c,marine_haze,zen*(1.0-smoothstep(-0.012,0.08,d.y))*(1.0-gloom));
	c = mix(c,marine_haze,habitats.y*(1.0-smoothstep(-0.014,0.066,d.y))*(1.0-gloom));
	if (arid>0.0) c = mix(c,dust_sky(d,c),arid*(1.0-gloom));
	if (sulphur>0.0) {
		// Stack exhaust drifts east into a broad layer above the pale
		// sulphur near the ground. Both layers meet the same depth fog.
		vec2 q = d.xz/(y+0.34)-vec2(0.006,-0.0015)*gt;
		float wind = fbm(q*vec2(1.61,4.52));
		float edge = fbm(d.xz*8.13+vec2(4.31,11.0)*d.y+0.91*wind);
		float level = y+0.126*(wind-0.5)+0.052*(edge-0.5);
		vec3 haze = mix(marine_haze,vec3(0.622,0.705,0.461),smoothstep(0.025,0.43,level));
		haze = mix(haze,vec3(0.217,0.421,0.394),smoothstep(0.26,0.86,level));
		float smoke = fbm(vec2(dot(d.xz,vec2(-0.69,0.77))*3.5-gt*0.018,y*9.2)+0.86*edge);
		float ash = smoothstep(0.19,0.58,level)*smoothstep(-0.68,0.86,d.x-0.49*d.z);
		float bank = smoothstep(0.31,0.76,smoke+0.24*(wind-0.5))*ash;
		haze = mix(haze,vec3(0.269,0.32,0.227),0.89*bank);
		haze += vec3(0.44,0.321,0.117)*pow(s,5.0);
		haze = mix(haze,clear_sky,smoothstep(0.975,1.0,s));
		float veil = smoothstep(0.50,0.79,edge+0.22*wind)*(1.0-smoothstep(0.18,0.49,y));
		float visible = sulphur*(1.0-gloom);
		float sunlight = visible*(1.0-night)*smoothstep(-0.19,0.32,sun_dir.y);
		if (sunlight > 0.0) {
			vec3 layer = normalize(d*vec3(0.86,1.68,0.86)+vec3(0.045,0.086,0.021)*(edge-0.5));
			vec3 cloud = mix(haze,cumulus(haze,layer),0.86-0.49*bank);
			cloud = mix(cloud,vec3(0.976,0.899,0.469),veil*0.31);
			c = mix(c,cloud,sunlight);
		}
		// Light from the works catches the underside of the night smog.
		vec3 dusk = mix(marine_haze,vec3(0.086,0.174,0.176),smoothstep(0.03,0.61,level));
		dusk += vec3(0.146,0.149,0.024)*veil;
		dusk *= 1.0-0.33*bank;
		c = mix(c,dusk,visible*0.866*night*(1.0-md));
		c = mix(c,marine_haze,sulphur*(1.0-smoothstep(-0.017,0.084,y)));
	}
	if (bow > 0.01) {      // opposite the sun, two arcs, the second one backwards
		vec3 ax = normalize(vec3(-sun_dir.x, -0.12, -sun_dir.z)); float an = acos(clamp(dot(d, ax), -1.0, 1.0));
		float b1 = (an - 0.70) / 0.085, b2 = 1.0 - (an - 0.90) / 0.11;
		vec3 h1 = clamp(abs(mod((1.0 - b1) * 0.78 * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0), h2 = clamp(abs(mod((1.0 - b2) * 0.78 * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
		float m1 = smoothstep(0.0, 0.18, b1) * smoothstep(1.0, 0.82, b1), m2 = smoothstep(0.0, 0.18, b2) * smoothstep(1.0, 0.82, b2);
		float up = smoothstep(-0.02, 0.08, d.y) * bow; c = mix(c, h1, m1 * 0.62 * up); c = mix(c, h2, m2 * 0.3 * up);
	}
	if (moon > 0.01) {
		vec3 mc = normalize(vec3(-0.45, 0.42, -0.78)); float q = dot(d, mc), disc = smoothstep(0.9905, 0.9912, q), crater = vnoise(d.xy * 38.0) * 0.35;
		c += vec3(0.9, 0.12, 0.14) * pow(max(q, 0.0), 40.0) * 0.55 * moon; c = mix(c, vec3(1.0, 0.24, 0.22) * (1.05 - crater), disc * moon);
	}
	if (glitch > 0.02) { vec2 gp = floor(vec2(atan(d.x, d.z) * 14.0, d.y * 30.0)); float h = hash21(gp + floor(gt * 3.0)); c = mix(c, h > 0.985 ? vec3(1.0, 0.24, 0.6) : vec3(0.24, 0.85, 0.96), step(0.972, h) * glitch * 0.8); }
	c += vec3(0.55, 0.52, 0.8) * flash * (0.5 + 0.8 * (1.0 - y));
	ALBEDO = c;
}
