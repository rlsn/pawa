shader_type spatial;
render_mode specular_disabled;
#include "toon.gdshaderinc"
#include "height.gdshaderinc"
#include "meadow.gdshaderinc"
#include "rust_moss.gdshaderinc"
#include "zen_verge.gdshaderinc"
#include "route_ground.gdshaderinc"
#include "geology.gdshaderinc"
#include "sector_field.gdshaderinc"
// Linear masks, not albedo. At 16 m per tile the nearest sand marks are
// just under 1.6 cm per texel. Mips and a second scale keep distant marks quiet.
uniform sampler2D ground_detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 zen_town;
varying float zen_light;
varying float route_wall;
// Staggered courses of warm grey paving by the retreat. Let the seams
// disappear before they narrow to a pixel, leaving the worn stone colour.
vec3 zen_stones(vec2 p, vec4 detail, float sunlit) {
	vec2 q = mat2(vec2(0.7071,0.7071),vec2(-0.7071,0.7071))*(p-zen_town);
	float close_up = 1.0-smoothstep(0.045,0.29,length(fwidth(q)));
	q += detail.gr*0.029;
	q /= vec2(1.53,0.82);
	q.x += 0.5*mod(floor(q.y),2.0);
	vec2 rim = (0.5-abs(fract(q)-0.5))*vec2(1.53,0.82);
	float joint = smoothstep(0.005,0.049,min(rim.x,rim.y));
	float tone = hash21(floor(q))-0.5;
	vec3 slate = mix(vec3(0.399,0.383,0.395),vec3(0.558,0.497,0.446),sunlit);
	return slate*(0.986+0.14*detail.g+close_up*(0.135*tone+0.32*(joint-0.925)));
}
vec4 soil_detail(vec2 p) {
	// Warp the sample positions by a few metres over a hillside. A chip
	// retains its scale close up, but the next copy never lines up with it.
	vec2 bend = vec2(vnoise(p*0.041),vnoise(p.yx*0.055+7.8))-0.5;
	vec2 q = mat2(vec2(0.84,0.543),vec2(-0.543,0.84))*p;
	vec4 small = texture(ground_detail,(p+3.27*bend)/16.0);
	vec4 wide = texture(ground_detail,(q-5.14*bend.yx)/37.0);
	// Raised shell chips in the baked tile have a pale plane and short lip.
	vec4 fine = small-0.5;
	fine.rg += 0.40*sign(fine.rg)*smoothstep(vec2(0.20),vec2(0.32),abs(fine.rg));
	return fine*(0.82+0.36*bend.x)+(0.49-0.40*bend.x)*(wide-0.5);
}

// Rock faces use a vertical projection instead of stretching the sand texture.
float strata_detail(vec3 p, vec3 n) {
	float wall_x = texture(ground_detail,p.zy/16.0).b;
	float wall_z = texture(ground_detail,p.xy/16.0).b;
	return mix(wall_x,wall_z,smoothstep(0.12,0.83,abs(n.z)))-0.5;
}
uniform float terrain_end;
uniform bool limestone = false;
vec3 grid_normal(ivec2 c) {
	return normalize(vec3(hfetch(c-ivec2(1,0))-hfetch(c+ivec2(1,0)),2.0/height_scale(),
			hfetch(c-ivec2(0,1))-hfetch(c+ivec2(0,1))));
}
// Reconstruct the bank normal with the same diagonal as the terrain mesh.
// Only the small cliff batches need these reads.
vec3 bank_normal(vec2 p) {
	vec2 g = height_grid(p);
	ivec2 c = ivec2(floor(g));
	vec2 f = fract(g);
	vec3 b = grid_normal(c+ivec2(1,0)), d = grid_normal(c+ivec2(0,1));
	if (f.x+f.y<=1.0) return normalize(grid_normal(c)*(1.0-f.x-f.y)+b*f.x+d*f.y);
	return normalize(grid_normal(c+ivec2(1))*(f.x+f.y-1.0)+b*(1.0-f.y)+d*(1.0-f.x));
}
varying vec3 wp;
varying vec4 region;
varying vec3 brine_field;
varying float volcanic;
varying float coastal_light;
uniform vec3 pit = vec3(0.0);      // where the ground is open: x, z, radius
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Keep regional lookups in the vertex stage. The foliage, paths, shadows
	// and sky already use the full WebGL fragment texture budget.
	vec2 strata_uv = ((wp.xz+1280.0)/4.0+0.5)/vec2(textureSize(geology,0));
	region = textureLod(geology,strata_uv,1.5);
	brine_field = sector_field(wp.xz);
	volcanic = textureLod(geology,strata_uv,0.0).b;
	if (!limestone) {
		ivec2 c = ivec2(round(height_grid(wp.xz)));
		float h = hfetch(c);
		NORMAL = grid_normal(c);
		// On a shared edge, both tiles interpolate the very same end points.
		// An odd/odd midpoint is on the diagonal from lower left to upper right.
		ivec2 odd = c & ivec2(1);
		float dist = distance(wp.xz,cam_pos.xz);
		if (dist>terrain_end-88.0 && odd!=ivec2(0)) {
			ivec2 diagonal = ivec2(odd.x,-odd.y);
			float line = 0.5*(hfetch(c-diagonal)+hfetch(c+diagonal));
			float t = smoothstep(terrain_end-88.0,terrain_end,dist);
			h = mix(h,line,t);
			// Collapse the lighting along the same edge before dropping vertices.
			vec3 coarse = grid_normal(c-diagonal)+grid_normal(c+diagonal);
			NORMAL = normalize(mix(NORMAL,coarse*0.5,t));
		}
		VERTEX.y = h; wp.y = h;
	}
}
// A narrow salt wash, windblown hematite and exposed grey shale on the
// same bedrock. Align the ripple crests with the lee slopes of the dunes.
vec3 badlands(vec3 pos, vec3 n, float road_dist, vec4 detail, float relief, float big, float fine) {
	vec2 p = pos.xz;
	vec2 wind = mat2(vec2(0.93,-0.37),vec2(0.37,0.93))*p;
	float wash = vnoise(wind*vec2(0.019,0.049)+0.27*big);
	float lee = vnoise(wind*vec2(0.042,0.18)+wash);
	float silt = smoothstep(0.15,0.86,wash*0.66+big*0.23+lee*0.11);
	vec3 iron = mix(vec3(0.315,0.119,0.135),vec3(0.566,0.238,0.211),silt);
	vec4 area = rust_field(p);
	vec2 basin = area.gb;
	// Broad windward shoulders shed their turf. Use the same drainage
	// field as the shrubs, leaving the brightest earth for the track.
	float facing = dot(n.xz,vec2(0.92,0.39));
	float fall = 0.74*(1.0-area.r)+0.18*wash+0.08*lee-facing*0.21;
	float bed = smoothstep(0.51,0.82,fall)*(1.0-0.83*basin.g);
	float deposit = smoothstep(0.67,0.88,fall+0.02*fine);
	vec3 dune = mix(vec3(0.555,0.252,0.202),vec3(0.65,0.406,0.333),deposit);
	iron = mix(iron,dune,bed);
	float crust = 1.0-smoothstep(0.15,3.0,pos.y+0.48*big+0.28*detail.a);
	iron = mix(iron,vec3(0.508,0.347,0.32),crust);
	// Short drifts of sand on the lee side. No global ripple phase.
	float scallop = vnoise(wind*vec2(1.57,0.32)+lee*2.3+detail.a*0.38);
	float crest = (scallop-0.5)*bed*smoothstep(0.37,0.8,lee);
	iron *= 0.973+0.029*fine+0.062*crest+0.12*detail.a;
	// Wind exposes darker shelves dotted with dust along the ridges.
	float band = pos.y*0.38+wind.y*0.018+big*0.42+0.13*relief;
	float chip = abs(fract(band)-0.5);
	float pale = (1.0-smoothstep(0.019,0.10,chip))*(1.0-smoothstep(0.18,0.64,fwidth(band)));
	float outcrop = smoothstep(0.043,0.248,1.0-n.y+0.064*(big-0.5)+0.054*relief);
	vec3 shale = mix(vec3(0.136,0.14,0.147),vec3(0.262,0.265,0.269),n.y*0.62+0.38*wash);
	shale *= 0.92+0.16*stripes(band*0.56)+0.15*pale+0.36*relief;
	float foot = smoothstep(0.10,0.68,basin.g+basin.g*(fine*0.25+big*0.48-0.27));
	vec3 dry = mix(iron,shale,max(outcrop,0.86*foot));
	// Compaction exposes a lighter mixture of silt and iron sand. The same
	// grit continues through both shoulders, even across dry junctions.
	vec4 cover = rust_cover(p,pos.y,road_dist,area);
	vec3 pile = cover.xyz;
	float edge = clamp(cover.w+(detail.a*0.64+0.33*(pile.z-0.5))*4.0*cover.w*(1.0-cover.w),0.0,1.0);
	float seep = 0.44*area.r+0.36*vnoise(p*0.158+wash)+0.20*lee;
	float stain = smoothstep(0.476,0.665,seep)*smoothstep(0.018,0.39,edge);
	// Long scuffs follow the bend using distance to the centreline. Crosswind
	// deposits interrupt them so they do not form a pair of painted stripes.
	float cross_track = min(road_dist,3.41*sqrt(max(0.0,1.0-basin.x)));
	float scuff = vnoise(vec2(cross_track*2.19+0.86*wash+0.37*fine,dot(p,vec2(0.21,-0.12))));
	float swept = vnoise(wind*vec2(0.23,1.12)+0.49*scuff+0.21*detail.a);
	float dust = smoothstep(0.17,0.84,0.30*big+0.22*scuff+0.24*swept+0.12*fine+0.12*pile.z+0.24*detail.a);
	vec3 loam = mix(vec3(0.480,0.285,0.220),vec3(0.625,0.452,0.358),dust);
	loam = mix(loam,iron,0.052+0.16*(1.0-smoothstep(0.55,1.0,dust))*smoothstep(0.86,2.85,cross_track));
	vec3 damp = mix(vec3(0.547,0.265,0.215),vec3(0.345,0.159,0.147),smoothstep(0.51,0.77,seep));
	float worn = 1.0-edge;
	dry = mix(dry,mix(loam,damp,stain),worn);
	float grit = smoothstep(0.115,0.38,abs(detail.g)+0.36*abs(detail.r));
	dry *= 1.0+0.21*detail.r+0.29*detail.g+0.054*detail.a;
	// Repeated footfall smooths the darkest grit in the middle of the path.
	float loose = smoothstep(0.08,0.63,edge);
	dry *= 1.0+worn*(0.17*detail.r+0.106*detail.g+0.084*detail.a-(0.058+0.076*loose)*grit);
	// Fine, matte fibres stay legible beyond the last tuft. The soil at
	// the edge is stained by the same colonies as the living blades.
	float mat = pile.x*smoothstep(0.76,0.934,n.y);
	vec4 nap = texture(ground_detail,(p+detail.aa*0.05)*0.32)-0.5;
	vec3 felt = felt_colour(pile,area.r);
	felt *= 0.99+0.28*nap.a+0.33*nap.r+0.22*detail.g;
	return mix(dry,felt,smoothstep(0.01,0.95,mat)*0.936);
}
void fragment() {
	if (distance(wp.xz, pit.xy) < pit.z) discard;
	vec4 m = mapsample(wp.xz);
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// Embed the last half metre of relief into the bank. Both materials
	// use the same turf, strata, normals and lighting at their intersection.
	float relief_weight = 0.0;
	if (limestone) {
		vec3 bank = bank_normal(wp.xz);
		float depth = (wp.y-hsample(wp.xz))*max(0.32,bank.y);
		relief_weight = smoothstep(0.016,0.53,depth);
		n = normalize(mix(bank,n,relief_weight*0.94));
	}
	vec3 facet = normalize(cross(dFdy(wp), dFdx(wp)));
	if (facet.y < 0.0) facet = -facet;
	vec4 detail = soil_detail(wp.xz);
	float relief = strata_detail(wp,n);
	float big = vnoise(wp.xz * 0.07), fine = vnoise(wp.xz * 0.9), fw = fwidth(fine) * 0.5 + 0.001;
	vec3 col = m.rgb * (0.70 + 0.17 * big + 0.05 * smoothstep(0.55 - fw, 0.55 + fw, fine));
	col *= 1.0+0.17*detail.a+0.14*detail.g;
	float snow = region.r;
	float sand = smoothstep(0.25, 0.4, m.r - m.b);
	// cliffs: faceted rock with strata
	float cliff = 1.0-smoothstep(0.70,0.80,n.y+(big-0.5)*0.08);
	float strata = mix(0.85 + 0.22 * stripes(wp.y * 0.16 + big * 0.7) + 0.08 * stripes(wp.y * 0.61), 0.92 + 0.1 * stripes(wp.y * 0.07 + big), snow);
	vec3 rock = mix(mix(vec3(0.33, 0.30, 0.29), vec3(0.46, 0.52, 0.62), snow), vec3(0.62, 0.32, 0.17), sand) * strata;
	float dark = 1.0-smoothstep(0.30,0.38,max(m.r,m.g)), blank = region.a;
	rock = mix(rock, mix(vec3(0.10, 0.075, 0.075), vec3(0.030, 0.035, 0.095), blank) * strata, dark);
	col = mix(col, rock*(1.0+0.24*relief), cliff);
	if (snow>0.0) col = mix(col,snowfield(wp,n,detail,relief,big),snow);
	if (region.b>0.0) col = mix(col,basalt(wp,n,detail,relief,big),region.b);
	vec4 habitat = surface_weights(wp.xz);
	vec3 weights = habitat.rgb;
	float plane_weight = mix(0.063,0.13*relief_weight,weights.b)*(1.0-0.8*snow);
	NORMAL = normalize((VIEW_MATRIX * vec4(mix(n,facet,cliff*plane_weight), 0.0)).xyz);
	// roads from the baked distance field
	float d = road_centre(wp.xz,m.a*24.0);
	float aa_road = clamp(0.5*fwidth(d),0.0,1.0);
	float road = 1.0-smoothstep(5.1-aa_road,5.5+aa_road,d);
	vec3 asphalt = vec3(0.17, 0.18, 0.215) * (0.9 + 0.2 * fine);
	// Two pairs of tyre tracks, with dirty snow gathering at the ploughed edge.
	float wheel = abs(abs(d-2.38)-0.82);
	asphalt *= 1.0+0.13*detail.g+0.055*detail.a-0.084*(1.0-smoothstep(0.08,0.47,wheel));
	float slush = smoothstep(3.86,5.47,d+0.43*(big-0.5)+0.18*detail.a);
	asphalt = mix(asphalt,vec3(0.53,0.59,0.67),snow*slush*0.84);
	float paint = (1.0-smoothstep(0.05-aa_road,0.20+aa_road,abs(d-4.55)))*(1.0-smoothstep(0.11,0.55,aa_road));
	asphalt = mix(asphalt, vec3(0.72, 0.70, 0.62), paint * 0.75);
	float centre = (1.0-smoothstep(0.095-aa_road,0.22+aa_road,d))*(1.0-smoothstep(0.24,0.86,aa_road));
	asphalt = mix(asphalt,vec3(0.89,0.655,0.23),centre*(0.92+0.11*detail.g));
	col = mix(col, col * 0.72, smoothstep(7.5, 5.5, d));
	col = mix(col, asphalt, road);
	if (brine_field.x>0.0) {
		vec3 mat = brine_mat(wp.xz,wp.y,brine_field,d);
		vec3 turf = brine_color(mat,brine_field);
		vec3 basin = sulphur(wp,n,detail,mat,turf,brine_field.y,d);
		col = mix(col,basin,brine_field.x);
	}
	vec4 highway = highway_mask(wp.xz);
	route_wall = highway.r*smoothstep(0.08,0.36,1.0-n.y);
	if (highway.r>0.0) {
		vec3 valley = highway_surface(wp,n,highway,d,detail,relief,big,fine);
		col = mix(col,valley,highway.r);
		NORMAL = normalize(mix(NORMAL,(VIEW_MATRIX*vec4(facet,0.0)).xyz,route_wall*0.14));
	}
	coastal_light = weights.b*(1.0-night)*(1.0-wet);
	zen_light = 0.0;
	if (coverage(weights) > 0.001) {
		float zen;
		vec4 field = spring_field(wp.xz,weights,zen);
		vec2 p = wp.xz;
		vec3 flowers = vec3(0.0);
		if (zen>0.0) {
			zen_light = zen*0.18;
			flowers = zen_banks(p,wp.y);
			vec3 soft = normalize(mix(n,vec3(0.0,1.0,0.0),0.55));
			NORMAL = normalize(mix(NORMAL,(VIEW_MATRIX*vec4(soft,0.0)).xyz,zen));
		}
		float grain = 0.014*(fine-0.5)+0.16*detail.a+0.062*detail.g;
		vec3 turf = pasture(p,field.b,weights,zen,flowers)*(1.001+grain*(1.0-0.63*zen));
		// Cool bracken in shaded gullies, pale bent grass on open ridges.
		float hollow = (1.0-smoothstep(1.3,9.2,wp.y+2.0*big))*weights.g;
		turf = mix(turf,vec3(0.075,0.212,0.161),hollow*(0.23+0.32*field.b));
		float knoll = smoothstep(0.07,0.55,dot(n.xz,vec2(0.79,0.61)));
		turf += vec3(0.043,0.036,0.011)*knoll*weights.r*(1.0-zen);
		// Replace part of the sunlit tips with a soft wash in the same places
		// on the ground, so the transition to fewer blades never draws a ring.
		vec2 wind_uv = mat2(vec2(0.82,-0.57),vec2(0.57,0.82))*p;
		float sweep = gust_bank(wind_uv,weights.b);
		if (zen>0.0) {
			// A ground-locked layer of short strokes carries the same light
			// through gaps between fans and out to the distant hills. Use the
			// existing mipmapped heath tile, not another grass mesh or sampler.
			vec2 comb = wind_uv+vec2(1.78*big,1.31*sweep)+wp.y*vec2(0.12,0.19);
			vec4 nap = texture(ground_detail,comb*vec2(0.048,0.081))-0.5;
			float tips = dot(nap.rga,vec3(0.082,0.10,0.138))+0.055*detail.a;
			float wind = sin(dot(p,vec2(0.32,0.19))-gt*1.8+flowers.y*2.5);
			float sheen = 0.021+0.029*(flowers.y-0.5)+0.011*wind;
			float light = (tips+sheen)*(0.74+0.26*sweep);
			turf += vec3(1.0,0.96,0.83)*light*zen*(1.0-0.86*field.a);
		}
		turf += vec3(0.039,0.026,0.007)*smoothstep(0.24,0.77,sweep)*(1.0-field.b)*(1.0-0.84*zen);
		float bank = mix(smoothstep(0.8,3.2,wp.y+fine*0.4),smoothstep(0.05,0.74,wp.y+fine*0.12),zen);
		vec3 sediment = vec3(0.67,0.625,0.486);
		if (zen>0.0 && wp.y<0.92) {
			// Wet peat between cushion plants. Silvery grit collects at the
			// waterline. Keep the mossy lip continuous with the grass roots.
			float line = wp.y+0.19*detail.g+0.067*detail.a+0.094*(fine-0.5);
			vec3 peat = mix(vec3(0.135,0.111,0.169),vec3(0.348,0.198,0.241),smoothstep(-0.08,0.37,line));
			float grit = smoothstep(0.09,0.45,detail.r+detail.g*0.46);
			peat *= 0.89+0.21*fine+0.32*detail.g+0.18*detail.a;
			peat += vec3(0.265,0.251,0.214)*grit;
			sediment = mix(sediment,peat,zen);
			bank = mix(bank,smoothstep(0.064,0.46,line+0.14*flowers.y),zen);
		}
		turf = mix(sediment,turf,bank);
		if (weights.b > 0.0) {
			// A damp, cool margin gives way to warm sand and bleached dunes.
			// Keep large quiet gaps in the ripples and clustered shell grit.
			float shore = wp.y+0.32*(big-0.5)+0.11*detail.a;
			float dry = smoothstep(0.18,2.1,shore);
			float lee = vnoise(p*vec2(0.14,0.25)+big);
			vec3 beach = mix(vec3(0.423,0.387,0.325),vec3(0.737,0.601,0.462),dry);
			beach += vec3(0.10,0.095,0.081)*(big-0.46)+vec3(0.047,0.041,0.030)*(lee-0.5);
			// Long, shallow ridges of windblown sand with quieter damp margins.
			vec2 breeze = mat2(vec2(0.96,0.28),vec2(-0.28,0.96))*p;
			float ripple = vnoise(breeze*vec2(0.36,2.68)+big*1.91+lee*1.34+0.33*detail.a);
			float ridges = smoothstep(0.40,0.83,lee);
			beach *= 1.0+dry*(0.089*(ripple-0.5)*ridges+0.28*detail.r)+0.095*detail.a-0.135*field.b;
			float bed = dune_grass(p,wp.y);
			// Let sand show through individual runners. Only the dense heart
			// leaves a solid mat of straw when the blades are distant.
			float fade = bed+(detail.a*0.42+detail.g*0.20)*bed*(1.0-bed)*3.4;
			float sheltered = (1.0-smoothstep(0.14,0.58,field.g))*(1.0-0.91*field.a);
			float cover = smoothstep(0.21,0.86,fade)*sheltered;
			vec3 straw = mix(beach,vec3(0.520,0.453,0.190),0.48);
			vec3 margin = mix(beach,straw,smoothstep(0.07,0.67,fade)*sheltered);
			turf = mix(turf,mix(margin,turf,cover*0.90),weights.b);
		}
		vec3 stone = mix(vec3(0.40,0.46,0.48),vec3(0.279,0.369,0.36),weights.g);
		stone = mix(stone,vec3(0.445,0.374,0.318),weights.b);
		vec3 face = stone*strata*(1.0+relief*0.24);
		if (weights.b>0.0) {
			// Read exposed bedding in elevation, not in plan. The face behind
			// the relief stays coherent on near-vertical sections and in fog.
			float outcrop = 1.0-smoothstep(0.59,0.88,n.y+0.035*(big-0.5));
			outcrop = max(max(outcrop,relief_weight),0.90*(1.0-smoothstep(0.40,0.74,n.y)));
			cliff = mix(cliff,outcrop,weights.b);
			float bed = vnoise(vec2(dot(p,vec2(0.077,-0.06)),wp.y*0.24+big*0.49));
			vec3 chalk = mix(vec3(0.278,0.337,0.387),vec3(0.551,0.523,0.465),smoothstep(-0.8,14.0,wp.y+2.1*big));
			// Thin weathered bands continue through the seams of neighbouring blocks.
			float bedding = wp.y*0.183+dot(p,vec2(0.013,-0.009))+0.35*big+0.15*bed;
			float seam_mask = vnoise(p*0.19+vec2(0.024,0.083)*wp.y);
			float layer = abs(fract(bedding+0.07*seam_mask+0.08*relief)-0.5);
			float split = (1.0-smoothstep(0.006,0.085,layer))*smoothstep(0.52,0.78,seam_mask);
			chalk *= 0.85+0.116*bed+0.082*big+0.13*relief+0.094*seam_mask-0.068*split;
			chalk *= mix(vec3(0.59,0.77,0.86),vec3(1.0),smoothstep(0.41,2.45,wp.y+bed*0.73));
			float rim = smoothstep(0.56,0.89,n.y)*smoothstep(0.37,0.79,big)*smoothstep(2.6,6.5,wp.y);
			chalk = mix(chalk,vec3(0.385,0.371,0.125),rim*0.72*(1.0-relief_weight));
			if (limestone) {
				float plane = 0.89 + (COLOR.r-0.48)*1.13;
				chalk *= mix(1.0,plane,relief_weight);
			}
			face = mix(face,chalk,weights.b);
		}
		// Grass runs over the full lip and down the face of each terrace.
		cliff *= 1.0-zen;
		turf = mix(turf,face,cliff);
		vec3 lawn = turf;
		float path = trail_edge(p,field.g)+0.094*detail.a+0.043*detail.g;
		vec3 soil = mix(vec3(0.556,0.456,0.352),vec3(0.715,0.620,0.480),big*0.53+fine*0.17+path*0.22);
		if (weights.g>0.0) soil = mix(soil,vec3(0.50,0.425,0.314)*(0.84+0.15*big+0.17*canopy_light(p)),weights.g);
		soil = mix(soil,mix(vec3(0.544,0.428,0.319),vec3(0.657,0.525,0.387),big),weights.b);
		soil = mix(soil,mix(vec3(0.536,0.398,0.344),vec3(0.709,0.579,0.488),big),zen);
		float wear = vnoise(p*vec2(0.74,1.65)+vec2(big,0.0));
		// Coarser grit remains at the verge. Worn centres are finer and
		// slightly cooler, without a ruled line along either edge.
		float tread = max(path,1.0-smoothstep(0.5,4.3,d+0.7*detail.a));
		soil *= 0.975+0.05*wear+(0.35-0.13*tread)*detail.g+0.072*detail.a+0.091*detail.r;
		soil *= mix(vec3(1.0),vec3(0.968,0.979,0.99),tread);
		soil *= 1.0 - 0.038*(1.0-smoothstep(0.0,0.18,abs(path-0.86)));
		// A steep crossing exposes limestone through the packed sand.
		float exposed = weights.b*(1.0-smoothstep(0.64,0.93,n.y+0.07*detail.g));
		float grit = smoothstep(0.52,0.82,wear+0.56*detail.g-0.39*relief);
		vec3 climbing = mix(soil,face,exposed*(0.22+0.55*grit));
		turf = mix(turf,climbing,smoothstep(0.32,0.78,path));
		// Town streets become compacted gravel beyond the last houses.
		float country = smoothstep(64.0,103.0,length(p-vec2(0.0,470.0)));
		float edge = mix(d,track_margin(p,d)+0.52*detail.a+0.25*detail.g,country);
		// Wear collects in long streaks. Keep only narrow traces on the
		// steeper passes so the exposed stone still reads from below.
		float stone_slope = weights.b*(1.0-smoothstep(0.46,0.85,n.y));
		float wash = (1.0-smoothstep(0.08,0.61,abs(edge-1.42+0.28*detail.a)));
		soil *= 1.0-0.038*wash*country;
		soil = mix(soil,face,stone_slope*(0.13+0.66*smoothstep(1.6,4.6,edge)));
		vec3 lane = mix(vec3(0.30,0.338,0.375)*(0.97+0.06*fine+0.18*detail.g),soil,country);
		lane = mix(lane,vec3(0.71,0.69,0.58),(1.0-country)*paint*0.72);
		lane = mix(lane,vec3(0.88,0.67,0.34),(1.0-country)*centre);
		float lane_mask = 1.0-smoothstep(5.0-1.58*country,5.65+0.71*country,edge);
		float shoulder = smoothstep(1.85,4.5,edge)*cliff*country;
		turf = mix(turf,lane,lane_mask*(1.0-shoulder));
		turf = mix(turf,face,shoulder*0.66);
		if (zen>0.0) {
			float plaza = 1.0-smoothstep(49.0,71.0,length(p-zen_town)+4.0*big);
			float approach = 1.0-smoothstep(92.0,113.0,length(p-zen_town)+2.0*fine);
			float paved = max(plaza*lane_mask,approach*smoothstep(0.52,0.84,path));
			vec3 tile = zen_stones(p,detail,big);
			turf = mix(turf,tile,zen*paved*(1.0-cliff));
			if (d<9.0 || field.g>0.0) {
				vec3 rim = zen_verge(p,d,field.g,zen_town);
				turf = mix(turf,zen_verge_surface(rim,lawn,soil,tile,approach,detail),zen*rim.z*(1.0-cliff));
			}
		}
		col = mix(col,turf,min(1.0,field.r/max(0.001,1.0-habitat.a)));
	}
	if (habitat.a>0.0) {
		vec3 dust = badlands(wp,n,d,detail,relief,big,fine);
		col = mix(col,dust,habitat.a);
	}
	col = mix(col, col * 0.74, wet * (1.0 - snow));
	ALBEDO = col;
	ROUGHNESS = 1.0;
	// molten rock: dark plates drifting on something much brighter
	float rim = 0.055+clamp(0.5*fwidth(wp.y),0.0,0.32);
	float lava = (1.0-smoothstep(lava_line-rim,lava_line+rim,wp.y))*(1.0-road);
	lava *= smoothstep(0.39,0.61,volcanic);
	if (lava > 0.0) {
		float plates = vnoise(wp.xz * 0.28 + vec2(gt * 0.05, gt * 0.03)) * 0.65 + vnoise(wp.xz * 0.9 - gt * 0.06) * 0.35;
		vec3 hot = mix(vec3(1.0, 0.22, 0.02), vec3(1.0, 0.72, 0.18), smoothstep(0.45, 0.25, plates));
		ALBEDO = mix(col, vec3(0.10, 0.04, 0.03), lava); EMISSION = hot * lava * mix(1.15, 0.12, smoothstep(0.50, 0.62, plates));
	}
	// a floor that never finished loading: glowing grid lines, some tiles lit
	blank *= 1.0-habitat.a;
	if (blank > 0.0) {
		vec2 g = abs(fract(wp.xz / 8.0 + 0.5) - 0.5);
		vec2 w = max(vec2(0.002),0.55*fwidth(wp.xz / 8.0));
		vec2 grid = (1.0-smoothstep(vec2(0.009)-w,vec2(0.009)+w,g))*min(vec2(1.0),vec2(0.014)/w);
		float line = max(grid.x,grid.y);
		vec2 id = floor(wp.xz / 8.0); float r1 = fract(sin(dot(id, vec2(12.9, 78.2))) * 43758.5);
		float tile = step(0.965, r1) * (0.5 + 0.5 * sin(gt * 1.7 + r1 * 900.0));
		vec3 neon = mix(vec3(0.05, 0.75, 1.0), vec3(1.0, 0.12, 0.55), step(0.985, r1));
		EMISSION += (vec3(0.06, 0.55, 0.85) * line * 0.75 + neon * tile * 0.55) * blank * (1.0 - road);
	}
}
void light() {
	// Cool skylight in the palm shadows, without lifting the lit sand.
	vec3 bounce = vec3(0.016,0.052,0.107)*(1.0-ATTENUATION)*coastal_light;
	vec3 ground = toon_light(NORMAL, LIGHT, mix(ATTENUATION,1.0,zen_light), LIGHT_COLOR)+bounce*LIGHT_COLOR*0.3183;
	float slope_light = smoothstep(-0.30,0.87,dot(NORMAL,LIGHT));
	vec3 clay_light = vec3(0.156,0.191,0.253)+vec3(0.652,0.672,0.713)*slope_light*ATTENUATION;
	ground = mix(ground,clay_light*LIGHT_COLOR*0.3183,brine_field.x);
	float sun = smoothstep(-0.08,0.88,dot(NORMAL,LIGHT));
	vec3 cliff = (vec3(0.054,0.067,0.105)+sun*vec3(0.85,0.77,0.71)*ATTENUATION)*LIGHT_COLOR*0.3183;
	DIFFUSE_LIGHT += mix(ground,cliff,route_wall);
}
