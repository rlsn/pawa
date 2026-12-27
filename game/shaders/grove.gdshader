shader_type spatial;
render_mode specular_disabled;
#include "toon.gdshaderinc"
#include "prop_fade.gdshaderinc"

// Shape and colour come from the mesh. Light a whole spray of leaves as a unit.
uniform sampler2D regions : filter_linear, repeat_disable;
uniform bool low_growth = false;
uniform bool blossom = false;
uniform sampler2D track_map : filter_linear, repeat_disable;
uniform vec2 track_origin;
uniform sampler2D sprig : filter_linear_mipmap, repeat_disable;
uniform sampler2D amber_spray : filter_linear_mipmap, repeat_disable;
varying float card;
varying vec3 wp;
varying vec3 tint;
varying float foliage;
varying float stone;
varying float basin_rock;
varying float forest;
void vertex() {
	show_range = prop_range(MODEL_MATRIX[3].xyz,INSTANCE_CUSTOM.x,UV2);
	if (show_range.y<=show_range.x) {
		VERTEX = vec3(0.0);
	} else {
		// Ferns and shrubs fold as a single plant under the same combat
		// footprint as the grass. Never shrink a trunk, a marker or a rock.
		if (low_growth) {
			vec2 root = MODEL_MATRIX[3].xz;
			vec2 uv = (root-track_origin)/vec2(textureSize(track_map,0));
			float edge = max(abs(uv.x-0.5),abs(uv.y-0.5));
			if (edge < 0.50) {
				vec2 cover = textureLod(track_map,uv,0.0).rg;
				float press = max(cover.r,cover.g)*(1.0-smoothstep(0.40,0.50,edge));
				VERTEX *= mix(vec3(1.0),vec3(0.66,0.10,0.66),smoothstep(0.04,0.76,press));
			}
		}
		// A few leaves spiral down from the long maple boughs. The same
		// branch-local centre drives every vertex, including the folded rim.
		bool loose = UV.x>3.7 && UV.y< -1.7;
		if (loose) {
			vec2 local = UV-vec2(4.0,-2.0);
			vec3 branch = VERTEX-vec3(local.x,0.0,local.y);
			float seed = hash21(floor((branch.xz+MODEL_MATRIX[3].xz)*3.0+0.31));
			float t = fract(gt*(0.060+seed*0.047)+seed*9.73);
			float phase = seed*24.2+t*16.0;
			float curl = 0.94*sin(phase*1.49);
			vec3 axis = vec3(cos(phase),0.0,sin(phase));
			vec3 wing = vec3(-axis.z*cos(curl),sin(curl),axis.x*cos(curl));
			float fade = smoothstep(0.03,0.15,t)*(1.0-smoothstep(0.79,0.97,t));
			branch.y *= 1.0-0.97*t;
			branch.xz += vec2(2.27,0.46)*t+axis.xz*(0.76+0.39*sin(phase*0.45));
			VERTEX = branch+(axis*local.x+wing*local.y+vec3(0.0,abs(local.y)*0.38,0.0))*fade;
			NORMAL = normalize(vec3(0.0,1.0,0.0)+wing*0.54);
		}
		wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		tint = COLOR.rgb;
		bool scrub = low_growth && UV.x>1.5 && abs(0.42-COLOR.a)<0.012;
		if (low_growth && !scrub) {
			float sky = smoothstep(0.04,0.67,VERTEX.y);
			tint *= mix(vec3(0.60,0.74,0.79),vec3(1.0),sky);
		}
		card = 1.0 - step(0.012,abs(0.42-COLOR.a));
		foliage = 1.0 - step(0.96,COLOR.a);
		stone = step(0.96,COLOR.a) * (1.0-step(0.995,COLOR.a));
		vec3 local_biome = textureLod(regions,(wp.xz+1280.0)/2560.0,0.0).gba;
		basin_rock = stone*local_biome.z;
		vec2 mix_area = local_biome.xy;
		forest = mix_area.x;
		tint *= mix(vec3(1.0),vec3(0.90,1.0,1.04),foliage*mix_area.x);
		tint *= mix(vec3(1.0),vec3(1.08,1.025,0.96),foliage*mix_area.y);
		if (low_growth && !scrub && mix_area.y>0.0 && tint.g>tint.b) {
			// A whole shrub shares one exposure. Group sheltered sage leaves
			// and sun-dried ochre tips without recolouring the pink flowers.
			float bank = vnoise(MODEL_MATRIX[3].xz*vec2(0.096,0.144));
			vec3 wash = mix(vec3(0.75,0.94,1.17),vec3(1.09,0.946,0.94),smoothstep(0.22,0.79,bank));
			tint *= mix(vec3(1.0),wash,foliage*mix_area.y);
		}
		float gust = sin(dot(wp.xz,vec2(0.32,0.19))-gt*2.3);
		float flutter = mix(1.0-COLOR.a,0.19+0.23*UV.y,card);
		if (UV.x>1.5 && card>0.5) {
			if (low_growth) {
				// Sun and lee colours vary across a whole slope. Keep the
				// warm reflected light painted into the base of each shrub.
				float sun = vnoise(MODEL_MATRIX[3].xz*vec2(0.081,0.123));
				tint *= mix(vec3(0.79,0.65,0.92),vec3(1.02,0.91,1.05),sun);
				tint *= mix(vec3(0.64,0.61,0.64),vec3(1.0),smoothstep(0.015,0.52,VERTEX.y));
			} else {
				float dye = hash21(floor(MODEL_MATRIX[3].xz*7.0));
				tint *= mix(vec3(0.87,0.78,1.06),vec3(1.025,1.04,0.94),dye);
			}
			// A tuft flexes around its centre. The maple fans are anchored
			// at the base of each bough instead.
			vec2 local = UV-vec2(2.5,0.5);
			float bend = low_growth ? min(1.0,4.0*dot(local,local)) : UV.y*UV.y;
			float ripple = sin(dot(wp.xz,vec2(1.23,0.81))-gt*3.15);
			flutter = 0.16+0.19*bend;
			VERTEX.y += bend*(0.024*gust+0.016*ripple);
		}
		if (blossom && card>0.5) flutter = 0.30*UV.y;
		VERTEX.xz += vec2(0.23,0.075)*flutter*gust*foliage;
	}
}
void fragment() {
	bool amber = UV.x>1.5 && card>0.5;
	// Where two sprays replace each other, recede along individual leaves
	// instead of stippling across their silhouette. The coarse cell proxy
	// has no LOD tag, and retains the normal distance fade.
	bool changing = amber && UV2.y>1.0;
	if (!changing && prop_hidden(FRAGCOORD.xy,show_range)) discard;
	float dist = distance(cam_pos,wp);
	float speckle = 1.0;
	vec3 petal = vec3(0.0);
	if (amber) {
		vec4 cut = texture(amber_spray,UV-vec2(2.0,0.0));
		// Reduce grazing-angle streaks on the cupped outer petals. Fade
		// coverage at the leaf scale while keeping the depth buffer opaque.
		float threshold = 0.36;
		if (low_growth) {
			vec3 face = normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
			float grazing = 1.0-smoothstep(0.03,0.30,abs(dot(face,VIEW)));
			threshold += 0.65*grazing*(1.0-smoothstep(5.0,11.0,dist));
		}
		if (cut.r<threshold) discard;
		petal = cut.gba/cut.r;
		if (changing) {
			float open = UV2.x<1.5 ? show_range.y : 1.0-show_range.x;
			float limit = UV.y*0.56+petal.x*0.32+petal.y*0.12;
			if (limit>open*1.95) discard;
		}
		speckle = low_growth ? 0.48+0.84*petal.x+0.08*petal.z : 0.56+0.61*petal.x+0.12*petal.z;
	} else if (card>0.5) {
		vec4 cut = texture(sprig,UV);
		if (cut.r < (blossom ? 0.36 : 0.43)) discard;
		if (blossom) petal = cut.gba/max(0.01,cut.r);
		else speckle = 0.60+0.64*cut.y/max(0.01,cut.x);
	}
	// Let the camera see through trunks and leaves crossing the character.
	// Keep the grove opaque everywhere else, including the rocks.
	if (stone < 0.5 && dist < 8.0) {
		vec3 ray = hero_pos + vec3(0.0,1.08,0.0) - cam_pos;
		float t = dot(wp-cam_pos,ray) / max(dot(ray,ray),0.01);
		if (t > 0.0 && t < 1.12) {
			float lateral = length(wp-cam_pos-ray*t);
			float radius = mix(1.45,0.78,t);
			float fade = (1.0-smoothstep(radius*0.72,radius,lateral)) * (1.0-smoothstep(0.94,1.12,t));
			float grain = fract(52.982 * fract(dot(floor(FRAGCOORD.xy),vec2(0.06711,0.00584))));
			if (grain < fade) discard;
		}
	}
	// Paint small paired leaves only in patches along the sunlit crowns.
	float wash = vnoise(wp.xz*0.34 + wp.y*vec2(0.20,0.43));
	vec3 painted = tint * (0.974 + wash*0.047)*speckle;
	if (amber) {
		float stroke = smoothstep(0.28,0.8,wash);
		if (low_growth) {
			painted *= mix(vec3(0.84,0.81,0.92),vec3(1.06,1.04,1.0),stroke);
			painted += vec3(0.128,0.093,0.081)*petal.y*smoothstep(0.54,0.89,petal.x);
		} else {
			painted *= mix(vec3(0.79,0.76,1.07),vec3(1.06,1.035,0.96),stroke);
		}
		float gold = smoothstep(0.49,0.91,petal.x)*petal.y;
		painted += vec3(0.072,0.057,0.021)*gold;
		painted += vec3(0.065,0.042,0.014)*gold*pow(1.0-abs(dot(NORMAL,VIEW)),2.0);
	}
	if (blossom && foliage>0.5) {
		// Shade all five petals together. G is petal light, B the warm
		// pollen and A the woody filaments beneath the flower heads.
		if (card>0.5) {
			painted *= mix(vec3(0.82,0.53,0.70),vec3(1.06,1.16,1.12),petal.x);
			painted = mix(painted,vec3(1.0,0.69,0.323),petal.y);
			painted = mix(painted,vec3(0.42,0.16,0.21),petal.z);
		}
		painted *= mix(vec3(0.91,0.82,0.93),vec3(1.03,1.07,1.02),smoothstep(0.22,0.82,wash));
	}
	if (stone > 0.5 && dist<110.0) {
		// A single broad brush stroke under the edge lights. Project into
		// height as well as XZ so faces never acquire vertical noise streaks.
		float bed = vnoise(vec2(dot(wp.xz,vec2(0.51,-0.32)),0.82*wp.y+wash*0.67));
		float lift = smoothstep(0.32,0.74,bed)*0.068-0.038;
		painted *= 1.0+lift*(1.0-smoothstep(65.0,110.0,dist));
		if (basin_rock>0.0) {
			// Thin broken bedding planes and chips on the hand-sized stones.
			// Vertical coordinates stay in metres, even across scaled props.
			vec2 cut = vec2(wp.x*0.87-wp.z*0.44,wp.y+wp.x*0.12+wp.z*0.06);
			float fleck = vnoise(cut*vec2(8.3,14.0)+wp.z*4.6);
			float seam = cut.y*3.14+0.83*bed+0.21*fleck;
			float split = 1.0-smoothstep(0.0,0.125+fwidth(seam),abs(fract(seam)-0.5));
			split *= (1.0-smoothstep(0.08,0.56,fwidth(seam)))*smoothstep(0.28,0.61,bed);
			vec3 stain = mix(vec3(0.77,0.76,0.84),vec3(1.25,1.19,1.11),smoothstep(0.19,0.83,bed*0.55+fleck*0.45));
			stain *= 0.91+0.22*fleck-0.21*split;
			painted *= mix(vec3(1.0),stain,basin_rock*(1.0-smoothstep(32.0,110.0,dist)));
		}
	}
	if (stone < 0.5 && foliage < 0.5 && dist < 32.0) {
		// Break vertical strokes into broader planes and patches of lichen.
		vec2 bark = vec2(dot(wp.xz,vec2(4.7,3.9)),wp.y*0.58);
		bark.x += 0.78*vnoise(wp.zy*1.36+wp.x);
		float flutes = vnoise(bark)*0.66+vnoise(bark*2.9)*0.34;
		float flake = smoothstep(0.57,0.68,flutes);
		float crease = 1.0-smoothstep(0.26,0.36,flutes);
		vec3 tint_bark = vec3(0.93,0.96,1.0)+vec3(0.22,0.17,0.10)*flake-crease*0.18;
		painted *= mix(vec3(1.0),tint_bark,1.0-smoothstep(17.0,32.0,dist));
	}
	if (forest>0.0 && stone<0.5 && dist<48.0) {
		float near_tree = forest*(1.0-smoothstep(23.0,48.0,dist));
		vec2 patch_uv = wp.xz-wp.y*vec2(0.32,0.42);
		float sun = canopy_light(patch_uv);
		float fleck = smoothstep(0.36,0.73,vnoise(patch_uv*2.63+wash));
		sun = smoothstep(0.18,0.91,0.71*sun+0.29*fleck);
		vec3 spot = mix(vec3(0.68,0.85,1.06),vec3(1.34,1.19,0.93),sun);
		painted *= mix(vec3(1.0),spot,near_tree*(1.0-0.48*foliage));
	}
	if (!blossom && foliage > 0.5 && card < 0.5 && dist < 64.0) {
		vec2 uv = (wp.xz + wp.y*vec2(0.49,1.15))*2.4;
		uv.x += floor(uv.y)*0.41;
		float seed = hash21(floor(uv));
		vec2 xy = fract(uv)-0.5;
		xy.y -= (seed-0.5)*0.36;
		xy.y -= 0.56*abs(xy.x);
		vec2 leaf = vec2((abs(xy.x)-0.144)*7.1, xy.y*11.0);
		float stroke = 1.0 - smoothstep(0.52,1.11,dot(leaf,leaf));
		float spray = smoothstep(0.38,0.73,wash)*smoothstep(0.24,0.61,seed);
		float local = 1.0 - smoothstep(18.0,64.0,dist);
		painted += vec3(0.080,0.066,0.027) * stroke * spray * local;
	}
	painted += foliage*vec3(0.020,0.018,0.008)*smoothstep(0.40,0.79,wash);
	ALBEDO = painted*(1.0-wet*0.16);
	ROUGHNESS = 1.0;
}
void light() {
	float sun = dot(NORMAL,LIGHT);
	float solid = 0.075+0.81*smoothstep(-0.24,0.68,sun);
	float leaf = 0.15+0.54*smoothstep(-0.29,0.82,sun);
	if (blossom) leaf = 0.225+0.36*smoothstep(-0.32,0.92,sun);
	float band = mix(solid,leaf,foliage);
	float shade = mix(ATTENUATION,1.0,0.14*foliage+0.08*stone);
	DIFFUSE_LIGHT += band*shade*LIGHT_COLOR*0.3183;
}
