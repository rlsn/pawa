shader_type spatial;
render_mode specular_disabled;
#include "toon.gdshaderinc"
#include "height.gdshaderinc"
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ivec2 c = ivec2(round((wp.xz + 1024.0) / 4.0));
	float h = hfetch(c);
	VERTEX.y = h; wp.y = h;
	NORMAL = normalize(vec3(hfetch(c - ivec2(1, 0)) - hfetch(c + ivec2(1, 0)), 8.0, hfetch(c - ivec2(0, 1)) - hfetch(c + ivec2(0, 1))));
}
void fragment() {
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
	col = mix(col, col * 0.74, wet * (1.0 - snow));
	ALBEDO = col;
	ROUGHNESS = 1.0;
}
void light() { DIFFUSE_LIGHT += toon_light(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR); }
