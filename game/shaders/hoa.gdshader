shader_type spatial;
render_mode ambient_light_disabled;
#include "toon.gdshaderinc"

// The imported glTF supplies these three textures on both skinned surfaces.
// Base color is sRGB. The tangent normal and packed occlusion/roughness/metal
// channels are data, as is the scalar contact shadow stored in COLOR.r.
uniform sampler2D base_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D orm_tex : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 glow_col : source_color = vec4(1.0, 0.85, 0.54, 1.0);
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 aura : source_color = vec4(0.0);
uniform float flash = 0.0;
uniform float dissolve = 0.0;
varying vec3 local_pos;
varying vec3 reflectance;
varying float cavity;

void vertex() {
    local_pos = VERTEX;
}

void fragment() {
    vec3 pigment = texture(base_tex, UV).rgb * tint.rgb;
    vec3 orm = texture(orm_tex, UV).rgb;
    // A second UV set follows the rigid plates. Use very narrow washes at
    // plank seams, a broken sunlit edge on enamel and cooler recessed teeth.
    float code = UV2.x * 16.0;
    int region = int(floor(code));
    vec2 panel = clamp(vec2((fract(code)-0.09)/0.82, (0.95-UV2.y)/0.90), vec2(0.0), vec2(1.0));
    float top = panel.y;
    vec2 seam = min(panel, 1.0-panel);
    vec2 aa = clamp(fwidth(panel), vec2(0.001), vec2(0.14));
    float line = 1.0 - smoothstep(0.002, 0.010 + 0.8*aa.x, seam.x);
    float accent = 1.0 - smoothstep(0.001, 0.011 + 0.65*aa.y, 1.0-top);
    if (region == 1) {
        float footing = 1.0 - smoothstep(0.0,0.15,top);
        float eave = smoothstep(0.88,1.0,top);
        pigment *= vec3(1.0, 0.994, 0.984) - 0.104 * line - footing*vec3(0.06,0.081,0.117) - eave*vec3(0.105,0.096,0.081);
    } else if (region == 2 || region == 6) {
        pigment *= mix(vec3(0.86, 0.77, 0.76), vec3(1.00, 0.99, 0.96), smoothstep(0.0,0.88,top));
        pigment += vec3(0.09,0.083,0.065) * accent;
    } else if (region == 3) {
        pigment *= 0.89 + 0.14 * top - 0.055 * line;
        pigment += vec3(0.075,0.086,0.098) * accent;
    } else if (region == 4) {
        float recess = smoothstep(0.58, 1.0, top) + 0.34*(1.0-smoothstep(0.02,0.23,top));
        pigment *= vec3(0.957,0.966,0.977) - vec3(0.24,0.23,0.196) * recess;
    } else if (region == 5) {
        pigment *= 0.87;
    } else if (region == 7) {
        pigment *= 0.88 + 0.12 * top - 0.095 * line;
    } else if (region == 8) {
        // A dark forged underside stays legible against the white garden wall.
        // Only the honed facet catches the bright ribbon above the spine.
        float cutting_edge = panel.x * smoothstep(0.39,0.56,top);
        pigment *= mix(vec3(0.33,0.39,0.47), vec3(0.67,0.71,0.76), top);
        pigment = mix(pigment, vec3(0.91,0.94,0.96), cutting_edge);
        orm.g = mix(0.51,0.28,cutting_edge);
    } else if (region == 9) {
        pigment += vec3(0.06, 0.095, 0.155) * (1.0-smoothstep(0.055,0.085,abs(top - panel.x*0.46 - 0.34)));
    } else if (region == 11) {
        pigment *= 1.08;
    }
    float metal = orm.b;
    float rough = clamp(orm.g - 0.12 * wet, 0.23, 0.95);
    float occlusion = orm.r * mix(0.35, 1.0, COLOR.r);
    cavity = occlusion;
    ALBEDO = mix(pigment, vec3(1.0), flash);
    METALLIC = metal;
    ROUGHNESS = rough;
    AO = occlusion;
    NORMAL_MAP = texture(normal_tex, UV).rgb;
    NORMAL_MAP_DEPTH = 0.72;
    // Use large, stable paint shapes for sky and grass reflections. The
    // fine normal map only breaks up the direct highlight.
    vec3 N = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
    vec3 R = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz);
    float ndv = clamp(dot(VIEW, NORMAL), 0.0, 1.0);
    float grazing = pow(1.0 - ndv, 4.0);
    vec3 sky = mix(vec3(0.88, 0.933, 1.0), vec3(0.51, 0.62, 0.88), night);
    vec3 ground = mix(vec3(0.94, 0.88, 0.80), vec3(0.46, 0.44, 0.59), night);
    vec3 bounce = mix(ground, sky, smoothstep(-0.93, 0.21, N.y));
    float overcast = mix(1.0, 0.80, night);
    float hemi = 0.575 + 0.11 * N.y + 0.067 * N.x;
    if (region == 1 || region == 7) {
        // Soft, cool sky on the shaded elevation, warm wash on the sunward one.
        float shade = smoothstep(-0.35,0.32,N.z*0.86+N.x*0.34);
        bounce *= mix(vec3(0.81,0.88,1.01), vec3(1.02,1.0,0.98),shade);
    }
    float sky_band = smoothstep(0.05 - rough*0.36, 0.14 + rough*0.36, R.y);
    float stripe = 1.0 - smoothstep(0.03, 0.045 + rough*0.30, abs(R.y - 0.46));
    float gloss = 1.0 - rough;
    vec3 reflection = mix(ground*0.44, sky*0.98, sky_band) + sky*stripe*gloss*0.64;
    if (region == 10) hemi += 0.08;
    reflectance = mix(vec3(0.04), pigment, metal);
    vec3 indirect = bounce * pigment * hemi * (1.0 - metal);
    indirect += reflection * reflectance * (0.88 + 0.12 * gloss);
    if (region == 8) {
        indirect += vec3(0.10,0.145,0.19)*panel.x*smoothstep(0.48,0.63,top);
    }
    indirect += sky * grazing * (0.035 + 0.16 * gloss) * (1.0 - 0.58 * metal);
    float alert = smoothstep(0.58, 0.92, aura.a);
    float edge = mix(0.13, 0.96, alert);
    EMISSION = indirect * occlusion * overcast * (1.0 - flash);
    EMISSION += aura.rgb * aura.a * edge * (0.08 + 0.86 * grazing) + vec3(flash);
    if (region == 8) {
        EMISSION += aura.rgb * alert * 0.22 * panel.x;
    }
    if (dissolve > 0.0) {
        float d = vnoise(local_pos.xy * 7.0 + local_pos.z * 5.0);
        if (d < dissolve) discard;
        EMISSION += glow_col.rgb * (1.0 - step(dissolve + 0.08, d)) * 2.0;
    }
}

void light() {
    float nl = dot(NORMAL,LIGHT);
    float nv = max(dot(NORMAL,VIEW),0.07);
    vec3 half_dir = normalize(LIGHT + VIEW);
    float nh = clamp(dot(NORMAL,half_dir),0.0,1.0);
    float vh = clamp(dot(VIEW,half_dir),0.0,1.0);
    // A warm two-step key over the cool hemispheric base.
    float ramp = 0.43 * smoothstep(-0.11, 0.09, nl) + 0.32 * smoothstep(0.28, 0.50, nl) + 0.25 * max(0.0,nl);
    // Retain the actual shadow tests. Limit hard glints across low resolution
    // cascades on the steel plates, without raising the map size for the level.
    vec3 energy = LIGHT_COLOR * 0.31830989 * ATTENUATION;
    DIFFUSE_LIGHT += vec3(1.0,0.978,0.936) * energy * ramp * 0.49 * mix(0.68,1.0,cavity);
    // Cook-Torrance with GGX, Schlick Fresnel and Smith visibility. Keep
    // the sun glint compact so thin bright edges read through a turn.
    float a = ROUGHNESS * ROUGHNESS;
    float a2 = a*a;
    float f = nh*nh*(a2 - 1.0) + 1.0;
    float D = a2 / max(f*f, 0.0001);
    float k = (ROUGHNESS + 1.0)*(ROUGHNESS + 1.0)*0.125;
    float V = 0.25 / (mix(nv,1.0,k) * mix(max(nl,0.0),1.0,k));
    vec3 F = reflectance + (vec3(1.0) - reflectance) * pow(1.0 - vh, 5.0);
    vec3 spec = D * V * F * max(nl,0.0);
    SPECULAR_LIGHT += energy * cavity * (spec / (1.0 + 3.8 * spec));
}
