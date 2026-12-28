shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "toon.gdshaderinc"
#include "height.gdshaderinc"
#include "meadow.gdshaderinc"
#include "rust_moss.gdshaderinc"
uniform vec3 last_step;
#include "zen_verge.gdshaderinc"
#include "route_grass.gdshaderinc"
uniform sampler2D geology : filter_linear_mipmap, repeat_disable;
#include "sector_field.gdshaderinc"
uniform vec2 zen_town;
uniform bool understory = false;
uniform bool short_blades = false;
uniform bool mid_blades = false;
uniform sampler2D track_map : filter_linear, repeat_disable;
uniform vec2 track_origin;
// Nested patches of distant grass, curved blades and fine ground cover.
uniform float span = 96.0;
uniform vec3 pit = vec3(0.0);
varying vec3 vc; varying float spring_shadows;
varying vec2 bank_slope;
const float ZEN_GRASS_RATIO = 0.70;

// The meadow and forest share a height reference. Each still uses its
// own growth pattern, so the meadow follows the painted banks.
float woodland_height(float lush, float clump, float seed) {
	if (short_blades) return 0.82+0.32*clump;
	float stalk = 0.61+0.37*lush+0.38*smoothstep(0.17,0.81,clump);
	return stalk*(0.86+0.33*seed);
}

void vertex() {
	vec2 cell = INSTANCE_CUSTOM.xy * span;
	vec2 c = cam_pos.xz;
	// Spend the near patch in front of the lens. Wrapping keeps the roots fixed.
	if (understory) c -= INV_VIEW_MATRIX[2].xz * (short_blades ? 4.2 : mid_blades ? 8.2 : 6.1);
	vec2 w = c + mod(cell - c, span) - span * 0.5;
	float dist = distance(w, c);
	// The square wraps outside the last fade of every layer (at most
	// half a span). Skip whole collapsed tufts, except at the player's
	// feet where the contact displacement is independent of blade height.
	// The same goes for the marble, whatever would grow there. Only looks up the height on the lake.
	if ((dist > span * 0.501 && distance(w, hero_pos.xz) > 2.0) || (length(w) <= 127.0 && on_marble(w, hsample(w)))) {
		VERTEX = vec3(0.0);
		NORMAL = vec3(0.0, 1.0, 0.0);
		vc = vec3(0.0);
		bank_slope = vec2(0.0);
		spring_shadows = 0.0;
	} else {
		vec4 m = mapsample(w);
		float h = hsample(w);
		vec2 rise = vec2(hsample(w+vec2(2,0)), hsample(w+vec2(0,2))) - h;
		float slope = abs(rise.x)+abs(rise.y);
		// Every near layer replaces both the base height and spread below.
		float s = 0.0;
		if (!understory) {
			float green = smoothstep(0.05, 0.14, m.g - max(m.r * 0.92, m.b));
			float dry = smoothstep(0.3, 0.4, m.r - m.b) * 0.35 * step(0.7, INSTANCE_CUSTOM.z);
			dry *= 1.0 - step(0.8, m.r) * step(m.g, 0.55);      // nothing grows on lava
			s = max(green, dry) * step(6.5, m.a * 24.0) * step(1.6, h) * smoothstep(2.6, 1.6, slope);
			s *= (1.0-smoothstep(span*0.23,span*0.5,dist)) * (0.55 + INSTANCE_CUSTOM.z * 0.75) * step(0.3, vnoise(w * 0.12) + INSTANCE_CUSTOM.w * 0.35);
			s *= smoothstep(1.2, 5.0, length(vec3(w.x, h, w.y) - cam_pos)) * 0.82;
			s *= step(pit.z + 9.0, distance(w, pit.xy));
		}
		vec4 habitat = surface_weights(w);
		vec3 weights = habitat.rgb;
		vec4 route = highway_mask(w);
		s *= (1.0-habitat.a);
		vec4 field = vec4(0.0);
		float zen = 0.0;
		float verge_dust = 0.0;
		vec3 flowers = vec3(0.0);
		if (coverage(weights)>0.0) field = spring_field(w,weights,zen);
		float meadow = field.r;
		spring_shadows = meadow*(1.0-0.09*zen);
		float wave = 0.0;
		float lush = 0.0;
		float spread = s;
		float fade = 1.0;
		float clump = 0.5;
		float tall_growth = 0.0;
		float carpet = 1.0;
		if (meadow > 0.0) {
			// Tall and short swathes follow the same contour, stretched across the
			// breeze. Most variation comes from the group, not the individual tuft.
			vec2 p = mat2(vec2(0.82,-0.57),vec2(0.57,0.82)) * w;
			// Longer sweeps on the dunes, shorter pockets of light in the woods.
			float bank = gust_bank(p,weights.b);
			float drift = vnoise(p * vec2(0.246,0.34) + bank*0.74);
			lush = smoothstep(0.33,0.68,bank*0.72 + drift*0.28);
			wave = sin(dot(w,vec2(0.32,0.19))-gt*1.8+bank*2.5);
			float height = short_blades ? (0.72+0.26*lush)*(0.92+INSTANCE_CUSTOM.z*0.16)
			                            : (0.44+0.67*lush)*(0.91+INSTANCE_CUSTOM.z*0.18);
			// The low tier stays continuous between the flowers and shrubs.
			height *= 1.0 - (short_blades ? 0.14 : 0.44)*smoothstep(0.06,0.54,field.b);
			// Tall bluejoint in the gaps, shorter growth under the trunks.
			// Weight the short tier separately to avoid a wall at the camera.
			if (weights.g > 0.0) {
				clump = vnoise(p*vec2(0.41,0.65)+bank*0.68);
				float wood = woodland_height(lush,clump,INSTANCE_CUSTOM.z);
				wood *= 1.0-0.60*smoothstep(0.07,0.68,field.b);
				height = mix(height,wood,weights.g);
			}
			float dry_land = smoothstep(1.0,2.4,h);
			if (zen>0.0) {
				flowers = zen_banks(w,h);
				// Blend neighbouring leaves in the overlap. The two ends of a
				// wash remain pure, even when the closest layer is in motion.
				float border = 4.0*flowers.x*(1.0-flowers.x);
				flowers.x += border*(INSTANCE_CUSTOM.w-0.5)*0.36;
				// The curved near and middle meshes stand about 13% taller
				// than the forest meshes before the tips curl in the wind.
				float pad = flowers.y;
				float wetland = 1.0-smoothstep(0.83,3.4,h);
				float fit = understory && !short_blades ? 0.92 : 1.02;
				float tuft = woodland_height(mix(pad,lush,0.42),pad,INSTANCE_CUSTOM.z);
				tuft *= ZEN_GRASS_RATIO*fit*(1.0-0.23*wetland);
				height = mix(height,tuft,zen);
				dry_land = mix(dry_land,smoothstep(0.052,0.46,h),zen);
			}
			float d = m.a*24.0;
			float cut = (1.0-smoothstep(0.14,0.61,trail_edge(w,field.g)))*smoothstep(4.7,7.3,track_margin(w,d));
			if (zen>0.0 && (d<9.0 || field.g>0.0)) {
				vec3 rim = zen_verge(w,d,field.g,zen_town);
				verge_dust = zen_dust(rim)*zen;
				cut = mix(cut,zen_verge_blades(rim,short_blades,INSTANCE_CUSTOM.z,h),zen*rim.z);
			}
			float grade = mix(1.0-smoothstep(1.3,2.5,slope),1.0-0.36*smoothstep(1.9,5.2,slope),zen);
			height *= cut*(1.0-0.92*field.a)*dry_land*grade;
			if (weights.b > 0.0) {
				carpet = dune_grass(w,h);
				// Thin by whole tufts across the outer metres. The remaining tips
				// have enough height to read as plants, even on the edge of a bank.
				float runner = vnoise(p*vec2(2.43,3.78)+0.64*drift);
				float pick = INSTANCE_CUSTOM.z*0.26+runner*0.74;
				float density = smoothstep(0.03,0.83,carpet);
				float tuft = smoothstep(-0.01,0.19,1.15*density-pick);
				height *= mix(1.0,tuft*(0.48+0.36*carpet),weights.b);
			}
			// Stagger the tails of overlapping layers. A root's weight is continuous
			// while panning. Even the last blade is gone before the patch wraps.
			float ragged = (bank-0.5)*0.084+(drift-0.5)*0.038;
			float rank = INSTANCE_CUSTOM.z-0.5;
			float begin = (short_blades ? 0.205 : mid_blades ? 0.159 : understory ? 0.18 : 0.21);
			fade = 1.0-smoothstep(begin+ragged+rank*0.115, min(0.498,0.452+ragged+rank*0.09),dist/span);
			// Ease only the blades almost touching the lens. Most of the foreground
			// is 1–3 m away and needs full coverage, even when looking downhill.
			float lens = length(vec3(w.x,h,w.y)-cam_pos);
			height *= smoothstep(0.24,short_blades ? 0.74 : 1.32,lens);
			// Keep the broad, distant geometry below the fine tips in close-ups.
			if (!understory) height *= mix(0.50,0.93,smoothstep(4.0,17.0,lens));
			if (mid_blades) height *= mix(0.54,1.0,smoothstep(3.0,13.0,lens));
			if (!understory) height *= mix(1.0,smoothstep(8.0,17.0,lens),zen);
			if (mid_blades) height *= mix(1.0,smoothstep(2.8,7.2,lens),zen);
			vec2 track_uv = (w - track_origin) / vec2(textureSize(track_map,0));
			float edge = max(abs(track_uv.x-0.5),abs(track_uv.y-0.5));
			vec2 cover = textureLod(track_map,track_uv,0.0).rg * (1.0 - smoothstep(0.40,0.50,edge));
			height *= 1.0 - 0.90 * cover.r;
			// On uphill sight lines even a single-height stem can hide the
			// torso. Bend the inner part only, leaving a continuous low carpet.
			height *= 1.0 - max(weights.g,zen)*(short_blades ? 0.16 : 0.53)*smoothstep(0.22,0.94,cover.g);
			// Keep the original clearance at attacks and along enemy sight lines.
			float clearance = max(weights.g,zen);
			if (clearance > 0.0 && !short_blades) {
				float clear = max(cover.r,cover.g);
				// A tall stem in front of the warning border can hide it at low
				// camera angles. Look a few metres past the stem along the view.
				if (lens < 16.0) {
					vec2 step_uv = normalize(w-cam_pos.xz+vec2(0.001)) / vec2(textureSize(track_map,0));
					float ahead = max(textureLod(track_map,track_uv+step_uv*2.0,0.0).r,
					                  textureLod(track_map,track_uv+step_uv*4.0,0.0).r);
					clear = max(clear,ahead*(1.0-smoothstep(12.0,16.0,lens)));
				}
				tall_growth = clearance*(1.0-clear);
			}
			// On a slope the tall tips may reach the line of sight. Lower just
			// those stems crossing the player silhouette, preserving the edges.
			if (clearance > 0.0 && lens < 8.0) {
				vec3 ray = hero_pos + vec3(0.0,0.95,0.0) - cam_pos;
				vec3 root = vec3(w.x,h,w.y);
				float along = clamp(dot(w-cam_pos.xz,ray.xz)/max(dot(ray.xz,ray.xz),0.01),0.0,1.0);
				vec3 gap = cam_pos+ray*along-root;
				float corridor = (1.0-smoothstep(0.38,1.03,length(gap.xz))) * (1.0-smoothstep(0.86,1.0,along));
				tall_growth *= 1.0 - corridor;
				height *= 1.0-clearance*corridor*(1.0-smoothstep(0.38,1.61,gap.y))*0.94;
			}
			// Thin the blade tips first, then lower them into the turf. Width
			// decays separately so a whole ring never folds down at once.
			float taper = fade * (1.8-0.8*fade);
			float width = (0.91+0.18*INSTANCE_CUSTOM.z)*(1.0-0.15*weights.b) * smoothstep(0.0,0.33,height);
			if (understory) {
				s = height*taper*meadow;
				spread = width*fade*meadow;
			} else {
				s = mix(s,height*0.68*taper,meadow);
				spread = mix(spread,0.57*width*fade,meadow);
			}
		} else if (understory) {
			s = 0.0;
			spread = 0.0;
		}
		float desert = route.r*(1.0-habitat.a)*(1.0-meadow);
		vec2 stand = vec2(0.0);
		if (desert>0.0) {
			stand = route_tufts(w,route,m.a*24.0);
			float group = stand.x;
			float rank = INSTANCE_CUSTOM.z;
			float lens = length(vec3(w.x,h,w.y)-cam_pos);
			float knots = stand.y;
			float pick = smoothstep(0.0,0.23,group-rank*(short_blades ? 0.38 : 0.72));
			float size = pick*(0.14+0.25*group+0.63*knots)*(0.74+0.40*INSTANCE_CUSTOM.w);
			if (short_blades) size = pick*(0.41+0.47*group+0.37*knots)*(0.8+0.39*rank);
			size *= smoothstep(0.37,1.19,h)*(1.0-smoothstep(1.0,2.5,slope));
			size *= smoothstep(0.3,0.99,lens)*step(pit.z+9.0,distance(w,pit.xy));
			if (!understory) size *= 0.53*smoothstep(8.0,16.0,lens);
			if (mid_blades) size *= 0.96*smoothstep(1.2,6.0,lens);
			vec2 uv = (w-track_origin)/vec2(textureSize(track_map,0));
			float edge = max(abs(uv.x-0.5),abs(uv.y-0.5));
			vec2 cover = textureLod(track_map,uv,0.0).rg*(1.0-smoothstep(0.4,0.5,edge));
			size *= 1.0-max(0.95*cover.r,0.65*cover.g);
			float tail = 1.0-smoothstep(0.20+rank*0.09,0.414+0.08*rank,dist/span);
			float width = smoothstep(0.0,0.24,size)*(0.74+0.22*rank+0.45*group);
			s = mix(s,size*tail,desert);
			spread = mix(spread,width*tail*(understory ? 1.0 : 0.39),desert);
			spring_shadows = mix(spring_shadows,1.0,desert);
		}
		// A very short undercoat, with slightly taller silk on the crowns.
		// Reuse the existing batches, so grass quality and draw count stay in sync.
		float rust = habitat.a;
		vec3 pile = vec3(0.0);
		vec3 velvet = vec3(0.0);
		float nap_fade = 0.0;
		if (rust>0.0) {
			vec4 area = rust_field(w);
			pile = cushion(w,h,m.a*24.0,area);
			float lens = length(vec3(w.x,h,w.y)-cam_pos);
			float room = smoothstep(0.18,0.72,lens)*smoothstep(pit.z+8.0,pit.z+10.0,distance(w,pit.xy));
			room *= 1.0-smoothstep(0.72,1.73,length(rise));
			float density = smoothstep(0.145,0.54,pile.x-0.092*INSTANCE_CUSTOM.z+0.13*(pile.z-0.5));
			float tail = (pile.y-0.5)*0.061+(INSTANCE_CUSTOM.z-0.5)*0.09;
			nap_fade = 1.0-smoothstep(0.206+tail,min(0.497,0.44+tail),dist/span);
			if (mid_blades) nap_fade *= smoothstep(3.0,8.8,lens);
			if (!understory) nap_fade *= smoothstep(6.0,14.0,lens);
			vec2 uv = (w-track_origin)/vec2(textureSize(track_map,0));
			float edge = max(abs(uv.x-0.5),abs(uv.y-0.5));
			float parting = textureLod(track_map,uv,0.0).r*(1.0-smoothstep(0.40,0.5,edge));
			float crest = (0.62+0.60*pile.y+0.134*pile.z)*(0.89+0.19*INSTANCE_CUSTOM.z);
			float coat = short_blades ? 0.445 : mid_blades ? 0.201 : understory ? 0.265 : 0.128;
			float loft = coat*crest*(0.54+0.46*pile.x)*room*density*nap_fade*(1.0-0.87*parting);
			float width = (short_blades ? 1.09 : understory ? 0.937 : 0.45)*room*density*nap_fade;
			// The neighbouring field already carries its fraction of the biome mix.
			s += loft*rust;
			spread += width*rust;
			velvet = felt_colour(pile,area.r);
			spring_shadows = min(1.0,spring_shadows+rust);
		}
		vec3 seep = sector_field(w);
		float toxic = seep.x*(1.0-meadow)*(1.0-rust)*(1.0-route.r);
		if (distance(w,pit.xy)<pit.z+9.0) toxic = 0.0;
		vec3 brine = vec3(0.0);
		if (toxic>0.0) {
			vec3 bed = brine_mat(w,h,seep,m.a*24.0);
			float lens = length(vec3(w.x,h,w.y)-cam_pos);
			float density = smoothstep(0.07,0.60,bed.x-0.24*INSTANCE_CUSTOM.z+0.12*(bed.z-0.5));
			float room = smoothstep(0.24,0.91,lens)*(1.0-smoothstep(0.76,1.63,length(rise)));
			vec2 uv = (w-track_origin)/vec2(textureSize(track_map,0));
			vec2 mark = textureLod(track_map,uv,0.0).rg*(1.0-smoothstep(0.40,0.50,max(abs(uv.x-0.5),abs(uv.y-0.5))));
			float trail = 0.081*(bed.z-0.5)+0.063*(INSTANCE_CUSTOM.z-0.5);
			float tail = 1.0-smoothstep(0.21+trail,min(0.493,0.431+trail),dist/span);
			if (!understory) tail *= smoothstep(6.0,15.0,lens);
			if (mid_blades) tail *= smoothstep(1.0,6.0,lens);
			float size = (short_blades ? 0.59 : mid_blades ? 0.39 : understory ? 0.43 : 0.21);
			float tuft = (0.64+0.55*bed.z+0.21*INSTANCE_CUSTOM.w)*(1.0-max(0.91*mark.r,0.52*mark.g));
			s = mix(s,size*tuft*tail*density*room,toxic);
			spread = mix(spread,(understory ? 1.07 : 0.47)*room*density*tail,toxic);
			spring_shadows = mix(spring_shadows,0.89,toxic);
			brine = brine_color(bed,seep);
			brine *= 1.0+tail*(0.044*(INSTANCE_CUSTOM.w-0.55)+0.056*(bed.z-0.5));
			brine += (vec3(0.114,0.117,0.043)*bed.z+vec3(0.079,0.084,0.021))*(UV.y-0.36)*tail;
		}
		float a = INSTANCE_CUSTOM.w * 6.283;
		vec3 v = VERTEX * vec3(spread,s,spread);
		// Lengthen tall stems without doubling wind or width.
		v.y *= mix(1.0, 1.5, meadow);
		v.y *= mix(1.0, 2.0, tall_growth);
		v.xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * v.xz;
		float seat = min(1.0,meadow+desert+rust+toxic)*dot(rise*0.5,v.xz)*(1.0-UV.y*0.68);
		if (zen>0.0 && slope>0.38 && spread>0.0) {
			seat = mix(seat,hsample(w+v.xz)-h,zen*smoothstep(0.38,1.3,slope));
		}
		float up = UV.y;
		float wind = sin(gt * 2.0 + w.x * 0.21 + w.y * 0.17) * 0.16 + sin(gt * 4.3 + w.x) * 0.05;
		wind = mix(wind,0.148+0.078*sin(w.y*1.12+w.x*0.44)+0.31*wind,desert);
		float bend = up*up*s*(short_blades ? 0.30 : 1.0);
		v.x += mix(wind*(1.0-0.86*rust),(0.092+wave*0.128+wind*0.09)*(1.0+0.46*weights.b-0.26*weights.g),meadow)*bend;
		v.z += meadow*wave*0.08*bend;
		// Neighbouring tussocks lean in different directions but share the gust.
		float lean = 4.1*clump + 0.62*sin(a + UV.x*5.2);
		v.xz += vec2(cos(lean),sin(lean))*weights.g*bend*(0.22+0.22*clump);
		// Fan the tips out from one tussock. The lower third stays nearly upright.
		v.xz += vec2(cos(a),sin(a))*bend*up*0.11*weights.g;
		if (understory) v.xz += vec2(0.012,-0.016)*sin(a+gt*2.1+UV.x*9.0)*bend;
		// The top third of neighbouring leaves trails the breeze together.
		float curl = zen*(0.55+0.45*flowers.x)*bend;
		v.xz += vec2(0.11+0.07*wave,0.13*sin(wave+flowers.y*2.4))*curl;
		v.y -= (0.064+0.027*wave)*up*curl;
		vec2 away = w - hero_pos.xz; float hd = length(away);
		float push = (1.0 - smoothstep(0.3, 1.7, hd)) * step(abs(hero_pos.y - h), 2.0);
		// Part grass at the boots, not in a broad circle around the player.
		float foot = (1.0-smoothstep(0.18,1.08,hd)) * step(abs(hero_pos.y-h),2.0);
		push = mix(push,foot,meadow+desert)*(1.0-rust);
		float part = mix(0.7,(short_blades ? 0.18 : 0.39)*min(1.0,s*6.0),meadow);
		part = mix(part,(short_blades ? 0.088 : 0.18)*s*up,max(zen,desert));
		part = mix(part,0.22*s*up,toxic);
		v.xz += vec2(0.16,0.056)*toxic*bend;
		v.xz += normalize(away + 0.001) * push * up * part;
		float press = push*mix(mix(0.55,0.78,meadow),0.56,zen);
		if (rust>0.0) {
			// Subtle combing and compression at contact; no bare halo around the feet.
			vec2 axis = last_step.xz-hero_pos.xz;
			float lag = clamp(dot(away,axis)/max(0.0001,dot(axis,axis)),0.0,1.0);
			float on_ground = 1.0-smoothstep(0.14,0.66,hd);
			float wake = (1.0-smoothstep(0.11,0.60,length(away-axis*lag)))*(1.0-0.59*lag);
			float load_at = max(on_ground,wake);
			load_at *= 1.0-smoothstep(0.29,0.77,abs(mix(hero_pos.y,last_step.y,lag)-h));
			press = mix(press,0.57*load_at,rust);
			vec2 comb = vec2(0.051+0.06*pile.y,0.06*pile.z-0.028);
			v.xz += rust*bend*(comb+normalize(away+0.001)*load_at*0.146);
			// Stubble lies along the pad, with just the top following the breeze.
			v.xz += rust*up*s*vec2(0.035,0.018)*pile.y;
		}
		float seated = min(1.0,zen+rust);
		v.y = (v.y+seat*(1.0-seated))*(1.0-press)+seat*seated;
		VERTEX = vec3(w.x, h, w.y) + v;
		NORMAL = vec3(0.0, 1.0, 0.0);
		bank_slope = -rise*(0.19*zen+0.38*rust);
		vc = m.rgb * mix(0.66, 1.0 + INSTANCE_CUSTOM.z * 0.16, up);
		if (meadow > 0.0) {
			vec3 turf = pasture(w,field.b,weights,zen,flowers);
			if (verge_dust>0.0) turf = zen_leaf_base(turf,verge_dust*(1.0-0.33*up));
			turf = mix(turf,vec3(0.554,0.484,0.158),weights.b*0.41*(1.0-smoothstep(0.17,0.77,carpet)));
			vec3 blade = turf*mix(vec3(0.94,0.958,0.99),vec3(1.022,1.01,0.975),lush);
			// A continuous cool base, with the sun tint shared by a whole patch.
			vec3 base = blade * vec3(0.87,0.91,0.94);
			vec3 tip = blade * vec3(1.086,1.073,1.012);
			tip += vec3(0.051,0.032,0.005) * lush * (1.0-field.b);
			tip += vec3(0.028,0.026,0.014) * smoothstep(-0.35,0.98,wave);
			// Sun catches the bent ends. Retain the cooler foot under palms.
			tip += weights.b*vec3(0.034,0.021,0.003)*(1.0-field.b);
			tip += weights.g*vec3(0.085,0.075,0.033)*clump;
			tip += vec3(0.018,0.035,0.049)*weights.g*(1.0-clump);
			tip *= (0.987+0.025*UV.x) * (short_blades ? 0.976 : 1.0);
			vec3 paint = mix(base,tip,up*up*(3.0-2.0*up));
			paint = mix(paint,blade,0.19*weights.g+0.37*weights.b);
			if (zen>0.0) {
				float lift = (0.88+0.12*wave)*(0.77+0.23*UV.x)*(0.86+0.28*flowers.y);
				vec3 silk = mix(turf*vec3(0.90,0.89,0.925),turf+vec3(0.100,0.094,0.089)*lift,up);
				paint = mix(paint,mix(turf,silk,(short_blades ? 0.74 : 1.0)*(1.0-0.52*push)),zen);
			}
			// Carry the same warm wash onto the soil as blades thin out.
			vc = mix(vc,mix(turf,paint,fade*(1.8-0.8*fade)),meadow);
		}
		if (desert>0.0) {
			float lee = smoothstep(0.12,0.87,route.b);
			float dry_tip = clamp(0.30+stand.y*0.47-0.29*lee+0.27*(INSTANCE_CUSTOM.z-0.5)+0.21*(UV.x-0.5),0.0,1.0);
			vec3 green_tip = mix(vec3(0.405,0.425,0.235),vec3(0.305,0.387,0.272),lee);
			vec3 blade = mix(green_tip,vec3(0.775,0.626,0.354),dry_tip);
			vec3 base = mix(vec3(0.381,0.323,0.184),vec3(0.241,0.243,0.156),stand.x);
			vec3 fibre = mix(base,blade,smoothstep(0.03,1.04,up));
			fibre *= (0.91+0.12*UV.x+0.08*INSTANCE_CUSTOM.w)*(1.0-0.065*lee);
			fibre += vec3(0.055,0.048,0.021)*smoothstep(0.68,1.0,up)*stand.y;
			vc = mix(vc,fibre,desert);
			bank_slope -= rise*0.28*desert;
		}
		if (rust>0.0) {
			velvet = mix(vec3(0.549,0.298,0.224),velvet,smoothstep(0.11,0.67,pile.x));
			vec3 root = velvet*vec3(0.894,0.894,0.934);
			vec3 tip = velvet*vec3(1.067,1.106,1.04)+vec3(0.068,0.047,0.032)*(0.41+0.49*pile.y+0.26*UV.x);
			vec3 fibre = mix(root,tip,smoothstep(0.03,0.94,up));
			fibre *= 1.0+0.068*(UV.x-0.5)-0.12*press;
			vc = mix(vc,mix(velvet,fibre,nap_fade),rust);
		}
		vc = mix(vc,brine,toxic);
		bank_slope -= rise*0.32*toxic;
	}
}
void fragment() {
	ALBEDO = vc * (1.0 - wet * 0.25);
	NORMAL = normalize((VIEW_MATRIX * vec4(bank_slope.x,1.0,bank_slope.y,0.0)).xyz);
	ROUGHNESS = 1.0;
}
void light() { DIFFUSE_LIGHT += toon_light(NORMAL, LIGHT, mix(1.0,ATTENUATION,spring_shadows*0.83), LIGHT_COLOR); }
