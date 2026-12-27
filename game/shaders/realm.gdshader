shader_type spatial;
render_mode specular_disabled;
#include "toon.gdshaderinc"
// The ground of a hidden place. COLOR = paint, COLOR.a = 1 floor, 0 ceiling. UV and UV2.x carry the light of lamps, lava and crystals.
uniform float glow = 1.0;      // how strongly that light shows
uniform float water = 0.0;     // light dancing on the sea floor
uniform bool islands = false;
uniform float lava_line = -1000.0;
uniform sampler2D ground_detail : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wp;
uniform float base = 0.0;       // what the heights of this place are counted from
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 facet = normalize(cross(dFdy(wp), dFdx(wp)));
	if (dot(facet, n) < 0.0) facet = -facet;
	float y = wp.y - base;
	float big = vnoise(wp.xz * 0.09 + wp.y * 0.05);
	float fine = vnoise(wp.xz * 0.9 + wp.y * 0.7);
	float grain = 0.09 + 0.5 * fwidth(fine);
	vec3 col = COLOR.rgb * (0.78 + 0.18 * big + 0.06 * smoothstep(0.55-grain, 0.55+grain, fine));
	float cliff = 1.0 - COLOR.a * smoothstep(0.57, 0.87, n.y);
	vec4 soil = texture(ground_detail, (wp.xz + 1.4 * big) / 16.0) - 0.5;
	col *= 1.0 + (0.19*soil.g + 0.13*soil.a) * (1.0-cliff);
	float cut = 0.0;
	if (islands) {
		// Pale, wind-swept grass above the bluish hanging rock.
		float tuft = vnoise(wp.xz * vec2(0.19, 0.66) + big * 1.3);
		col *= mix(vec3(1.0), vec3(0.80, 0.76, 0.93), cliff);
		col += vec3(0.074, 0.086, 0.062) * (1.0-cliff) * smoothstep(0.50, 0.85, tuft + 0.19*soil.r);
	} else if (water > 0.0) {
		// Sand waves settle in the shallows and give way to exposed reefs.
		vec2 p = mat2(vec2(0.8, -0.6), vec2(0.6, 0.8)) * wp.xz;
		float drift = vnoise(p * vec2(0.057, 0.17) + big);
		float ripple = vnoise(p * vec2(0.36, 2.19) + 1.8*drift + 0.25*soil.a);
		float sand = smoothstep(0.76, 0.95, n.y) * smoothstep(11.0, 42.0, y);
		float near_wave = 1.0 - smoothstep(0.08, 0.38, length(fwidth(p)));
		col *= 1.0 + sand * (0.22*soil.r + 0.13*near_wave*(ripple - 0.5)*smoothstep(0.20, 0.68, drift));
		col *= mix(vec3(1.0), vec3(0.73, 0.83, 0.87), cliff);
		cut = cliff * 0.09;
	} else {
		// Broken basalt strata follow elevation across the tunnel walls.
		float bed = vnoise(vec2(dot(wp.xz, vec2(0.14, -0.09)), y*0.39 + 0.57*big));
		float stone = mix(texture(ground_detail, wp.zy/16.0).b, texture(ground_detail, wp.xy/16.0).b,
				smoothstep(0.15, 0.82, abs(n.z))) - 0.5;
		float layer = stripes(0.5 + y * 0.21 + big * 0.55 + 0.08 * stone);
		float basalt = 0.76 + 0.24*bed + 0.16*layer*(1.0-bed) + 0.28*stone;
		col *= mix(vec3(1.0), vec3(0.80, 0.74, 0.86) * basalt, cliff);
		cut = cliff * 0.21;
	}
	n = normalize(mix(n, facet, cut));
	NORMAL = (VIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec3 lit = vec3(UV, UV2.x) * 2.0 * glow;
	float shade = 0.72 + 0.28 * n.y * COLOR.a;
	EMISSION = col * lit * shade * 0.72;
	if (water > 0.0) {
		vec2 p = wp.xz * 0.22 + gt * 0.05;
		float c = vnoise(p * 2.0 + gt * 0.35) * vnoise(p * 2.3 - gt * 0.3);
		EMISSION += vec3(0.35, 0.75, 0.85) * smoothstep(0.34, 0.5, c) * 0.16 * water * smoothstep(8.0, 70.0, y) * max(n.y, 0.0);
	}
	// Center the bright edge on the same threshold used for contact damage.
	float width = 0.06 + 0.5 * fwidth(y);
	float lava = COLOR.a * (1.0 - smoothstep(lava_line-width, lava_line+width, y));
	if (lava > 0.0) {
		float plates = vnoise(wp.xz * 0.35 + vec2(gt * 0.05, gt * 0.03)) * 0.65 + vnoise(wp.xz * 0.95 - gt * 0.06) * 0.35;
		col = mix(col, vec3(0.10, 0.04, 0.03), lava); EMISSION = mix(EMISSION, mix(vec3(1.0, 0.22, 0.02), vec3(1.0, 0.72, 0.18), smoothstep(0.45, 0.25, plates)) * mix(1.2, 0.2, smoothstep(0.50, 0.62, plates)), lava);
	}
	ALBEDO = col; ROUGHNESS = 1.0;
}
void light() { DIFFUSE_LIGHT += toon_light(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR); }
