shader_type spatial;
render_mode specular_disabled;
#include "toon.gdshaderinc"
#include "height.gdshaderinc"
#include "meadow.gdshaderinc"
varying vec3 wp;
uniform vec3 pit = vec3(0.0);      // where the ground is open: x, z, radius
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ivec2 c = ivec2(round((wp.xz + 1280.0) / 4.0));
	float h = hfetch(c);
	VERTEX.y = h; wp.y = h;
	NORMAL = normalize(vec3(hfetch(c - ivec2(1, 0)) - hfetch(c + ivec2(1, 0)), 8.0, hfetch(c - ivec2(0, 1)) - hfetch(c + ivec2(0, 1))));
}
void fragment() {
	if (distance(wp.xz, pit.xy) < pit.z) discard;
	vec4 m = mapsample(wp.xz);
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 facet = normalize(cross(dFdy(wp), dFdx(wp)));
	if (facet.y < 0.0) facet = -facet;
	float big = vnoise(wp.xz * 0.07), fine = vnoise(wp.xz * 0.9), fw = fwidth(fine) * 0.5 + 0.001;
	vec3 col = m.rgb * (0.70 + 0.17 * big + 0.05 * smoothstep(0.55 - fw, 0.55 + fw, fine));
	float snow = smoothstep(0.75, 0.9, min(m.r, m.b));
	float sand = smoothstep(0.25, 0.4, m.r - m.b);
	// cliffs: faceted rock with strata
	float cliff = smoothstep(0.80, 0.70, n.y + (big - 0.5) * 0.08);
	float strata = mix(0.85 + 0.22 * stripes(wp.y * 0.16 + big * 0.7) + 0.08 * stripes(wp.y * 0.61), 0.92 + 0.1 * stripes(wp.y * 0.07 + big), snow);
	vec3 rock = mix(mix(vec3(0.33, 0.30, 0.29), vec3(0.46, 0.52, 0.62), snow), vec3(0.62, 0.32, 0.17), sand) * strata;
	float dark = smoothstep(0.38, 0.30, max(m.r, m.g)), blank = dark * smoothstep(0.05, 0.11, m.b - m.r);
	rock = mix(rock, mix(vec3(0.10, 0.075, 0.075), vec3(0.030, 0.035, 0.095), blank) * strata, dark);
	col = mix(col, rock, cliff);
	NORMAL = normalize((VIEW_MATRIX * vec4(mix(n, facet, cliff * 0.9), 0.0)).xyz);
	// roads from the baked distance field
	float d = m.a * 24.0;
	float road = smoothstep(5.5, 5.1, d);
	vec3 asphalt = vec3(0.17, 0.18, 0.215) * (0.9 + 0.2 * fine);
	asphalt = mix(asphalt, vec3(0.72, 0.70, 0.62), smoothstep(0.20, 0.05, abs(d - 4.55)) * 0.75);
	asphalt = mix(asphalt, vec3(0.95, 0.75, 0.25), smoothstep(0.62, 0.42, d) * stripes((wp.x + wp.z) * 0.11));
	col = mix(col, col * 0.72, smoothstep(7.5, 5.5, d));
	col = mix(col, asphalt, road);
	vec4 field = spring_field(wp.xz);
	if (field.r > 0.001) {
		vec2 p = wp.xz;
		vec3 turf = pasture(p, field.b)*(0.99+0.025*fine);
		turf = mix(turf,vec3(0.67,0.625,0.486),1.0-smoothstep(0.8,3.2,wp.y+fine*0.4));
		turf = mix(turf,vec3(0.40,0.46,0.48)*strata,cliff);
		float path = trail_edge(p,field.g);
		vec3 soil = mix(vec3(0.556,0.456,0.352),vec3(0.715,0.620,0.480),big*0.53+fine*0.17+path*0.22);
		float wear = vnoise(p*vec2(0.74,1.65)+vec2(big,0.0));
		soil *= 0.967+0.062*wear;
		soil *= 1.0 - 0.038*(1.0-smoothstep(0.0,0.18,abs(path-0.86)));
		turf = mix(turf,soil,smoothstep(0.32,0.78,path));
		// Town streets become compacted gravel beyond the last houses.
		float country = smoothstep(64.0,103.0,length(p-vec2(0.0,470.0)));
		float edge = d+(fine-0.5)*country*0.84;
		vec3 lane = mix(vec3(0.30,0.338,0.375)*(0.97+0.06*fine),soil,country);
		lane = mix(lane,vec3(0.71,0.69,0.58),(1.0-country)*(1.0-smoothstep(0.07,0.21,abs(d-4.55)))*0.72);
		lane = mix(lane,vec3(0.88,0.67,0.34),(1.0-country)*(1.0-smoothstep(0.35,0.55,d))*stripes((p.x+p.y)*0.11));
		turf = mix(turf,lane,1.0-smoothstep(5.0-1.65*country,5.65+0.45*country,edge));
		col = mix(col,turf,field.r);
	}
	col = mix(col, col * 0.74, wet * (1.0 - snow));
	ALBEDO = col;
	ROUGHNESS = 1.0;
	// molten rock: dark plates drifting on something much brighter
	float lava = smoothstep(0.55, 0.92, m.r) * smoothstep(0.56, 0.46, m.g) * smoothstep(0.3, 0.2, m.b) * (1.0 - road);
	if (lava > 0.0) {
		float plates = vnoise(wp.xz * 0.28 + vec2(gt * 0.05, gt * 0.03)) * 0.65 + vnoise(wp.xz * 0.9 - gt * 0.06) * 0.35;
		vec3 hot = mix(vec3(1.0, 0.22, 0.02), vec3(1.0, 0.72, 0.18), smoothstep(0.45, 0.25, plates));
		ALBEDO = mix(col, vec3(0.10, 0.04, 0.03), lava); EMISSION = hot * lava * mix(1.15, 0.12, smoothstep(0.50, 0.62, plates));
	}
	// a floor that never finished loading: glowing grid lines, some tiles lit
	if (blank > 0.0) {
		vec2 g = abs(fract(wp.xz / 8.0) - 0.5); vec2 w = fwidth(wp.xz / 8.0);
		float line = max(smoothstep(0.5 - 0.012 - w.x, 0.5, g.x), smoothstep(0.5 - 0.012 - w.y, 0.5, g.y));
		vec2 id = floor(wp.xz / 8.0); float r1 = fract(sin(dot(id, vec2(12.9, 78.2))) * 43758.5);
		float tile = step(0.965, r1) * (0.5 + 0.5 * sin(gt * 1.7 + r1 * 900.0));
		vec3 neon = mix(vec3(0.05, 0.75, 1.0), vec3(1.0, 0.12, 0.55), step(0.985, r1));
		EMISSION += (vec3(0.06, 0.55, 0.85) * line * 0.75 + neon * tile * 0.55) * blank * (1.0 - road);
	}
}
void light() { DIFFUSE_LIGHT += toon_light(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR); }
