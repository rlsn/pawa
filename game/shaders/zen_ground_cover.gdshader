shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "toon.gdshaderinc"
#include "height.gdshaderinc"
#include "springs.gdshaderinc"
#include "zen.gdshaderinc"
#include "zen_verge.gdshaderinc"
uniform vec2 zen_town;
uniform sampler2D track_map : filter_linear, repeat_disable;
uniform vec2 track_origin;
varying vec3 tint;

// Keep each root fixed while the short patch follows the view. Outside
// the shoulder, collapse whole plants before sampling the terrain.
void vertex() {
	float span = 15.5;
	vec2 centre = cam_pos.xz-INV_VIEW_MATRIX[2].xz*6.85;
	vec2 root = centre+mod(INSTANCE_CUSTOM.xy*span-centre,span)-span*0.5;
	vec4 bed = zen_mask(root);
	float road = mapsample(root).a*24.0;
	float seed = INSTANCE_CUSTOM.z;
	float edge = max(abs(root.x-centre.x),abs(root.y-centre.y));
	float fade = 1.0-smoothstep(5.1+0.94*seed,7.71,edge);
	vec3 place = vec3(root.x,-31.0,root.y);
	tint = vec3(0.0);
	if (fade>0.0 && bed.r>0.20 && bed.a<0.91 && road>2.64 && bed.g<0.91 && (road<9.0 || bed.g>0.0)) {
		vec3 rim = zen_verge(root,road,bed.g,zen_town);
		if (rim.z>0.0 && rim.x> -1.24 && rim.x<3.08) {
			float h = hsample(root);
			float dry = smoothstep(1.08,2.16,h)*smoothstep(0.20,0.86,bed.r);
			float lane = smoothstep(2.64,3.43,road)*(1.0-smoothstep(0.72,0.91,bed.g));
			float near_ground = 1.0-smoothstep(5.0,12.0,abs(cam_pos.y-h));
			float growth = fade*dry*lane*rim.z*near_ground*(1.0-smoothstep(0.37,0.91,bed.a));
			// The 4.32 m shoulder grows mostly into the meadow. Alternate
			// pockets of low leaves with taller fans, leaving bare breaks.
			bool clover = UV.x<0.0;
			bool broad = UV.x>1.0;
			float colony = vnoise(root*vec2(1.74,1.37)+9.73);
			float hollow = vnoise(root.yx*vec2(0.49,0.72)+0.42*colony);
			float rank = 0.42*colony+0.36*hollow+0.22*seed;
			float front = smoothstep(-1.24,0.29,rim.x+0.88*(rank-0.5));
			float back = 1.0-smoothstep(1.25,3.08,rim.x);
			float loose = smoothstep(0.25,0.56,rank+0.20*rim.x);
			float runners = smoothstep(0.36,0.67,rank)*(1.0-smoothstep(0.53,2.12,rim.x));
			float fans = smoothstep(-0.43,0.70,rim.x+0.49*(seed-0.5))*smoothstep(0.22,0.64,0.57*hollow+0.43*seed);
			growth *= front*back*(clover ? runners : broad ? fans : loose);
			if (growth>0.001) {
				float a = INSTANCE_CUSTOM.w*6.283185;
				mat2 turn = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
				vec2 uv = (root-track_origin)/vec2(textureSize(track_map,0));
				float pressure = textureLod(track_map,uv,0.0).r;
				float foot = (1.0-smoothstep(0.22,0.86,distance(root,hero_pos.xz)))*step(abs(h-hero_pos.y),1.7);
				float stand = 1.0-max(0.96*pressure,0.73*foot);
				float size = (0.74+0.49*seed)*sqrt(growth);
				// Keep the outermost shoots small. The taller, broader leaves
				// bridge the bare road and the first full-height grass clumps.
				float shoulder = smoothstep(-0.94,1.56,rim.x+0.68*(colony-0.5));
				float spread = mix(1.0,clover ? 1.57 : 1.26,shoulder);
				float rise = clover ? (1.35+0.28*colony)*(1.0+0.68*shoulder)
				                    : (broad ? 0.75+0.88*shoulder : 0.47+1.31*shoulder);
				float wind = sin(dot(root,vec2(0.32,0.19))-gt*1.8+colony);
				vec2 q = root+turn*VERTEX.xz*size*spread;
				q.x += (clover ? 0.008 : 0.033)*wind*UV.y*UV.y*growth*stand;
				// Seat each leaflet independently, including across the
				// diagonals of the terrain mesh. No floating fans on slopes.
				place = vec3(q.x,hsample(q)+VERTEX.y*size*rise*stand,q.y);
				vec3 bank = zen_banks(root,h);
				vec3 turf = zen_turf(bank)*mix(vec3(1.0),vec3(0.75,0.94,1.11),night);
				float dust = zen_dust(rim);
				vec3 base = zen_leaf_base(turf,dust)*vec3(0.90,0.91,0.92);
				vec3 tip = zen_leaf_base(turf,dust*(clover ? 0.58 : 0.68));
				vec3 glint = clover ? vec3(0.080,0.079,0.032) : vec3(0.063,0.066,0.047);
				tint = mix(base,tip+glint*(0.72+0.32*colony),UV.y);
				tint *= (0.943+0.045*abs(UV.x)+0.058*colony)*(1.0-0.25*wet);
			}
		}
	}
	VERTEX = place;
	NORMAL = vec3(0.0,1.0,0.0);
}
void fragment() {
	ALBEDO = tint;
	NORMAL = normalize((VIEW_MATRIX*vec4(0.0,1.0,0.0,0.0)).xyz);
	ROUGHNESS = 1.0;
}
void light() { DIFFUSE_LIGHT += toon_light(NORMAL,LIGHT,mix(1.0,ATTENUATION,0.81),LIGHT_COLOR); }
