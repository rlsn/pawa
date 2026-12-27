// Each clump ends inside its own cell, even after moving its centre.
// The two sizes curl round the same bends but rarely crest together.
float zen_scallop(vec2 uv) {
	vec2 cell = floor(uv);
	vec2 shift = vec2(hash21(cell),hash21(cell+vec2(23.4,6.7)))-0.5;
	vec2 q = fract(uv)-0.5-shift*0.22;
	float cap = 1.0-smoothstep(0.002,0.146,dot(q,q));
	return cap*(0.81+0.38*shift.x);
}

// x is signed distance into the turf, y is the original footpath profile,
// z feathers back to the regular paving and mown edges inside the retreat.
// Use the raw road distance and path profile for both the soil and blades.
vec3 zen_verge(vec2 p, float road, float trail, vec2 town) {
	float outside = smoothstep(47.0,72.0,length(p-town));
	vec2 q = mat2(vec2(0.86,-0.51),vec2(0.51,0.86))*p;
	float sweep = vnoise(q*vec2(0.083,0.121))-0.5;
	float cut = vnoise(q*vec2(0.24,0.19)+sweep)-0.5;
	q += vec2(1.48*cut,2.37*sweep);
	float broad = zen_scallop(q/vec2(5.8,4.29));
	float toe = zen_scallop((q.yx+vec2(0.8,1.7))/vec2(2.08,2.76));
	// Sheltered banks extend into the road. In exposed reaches the soil
	// cuts back into the grass and leaves occasional isolated low pads.
	float reach = 1.54*sweep+1.09*cut-0.31+1.38*broad+0.75*toe;
	float lane = min(road-4.77+reach*(1.0-smoothstep(7.3,9.0,road)),road-3.37);
	// Decode the soft outer margin baked by ZenDrifts. Keeping it in
	// metres lets the same leaf shapes span narrow trails and wide roads.
	float path = 3.45*(sqrt(1.0-max(trail,40.0/255.0))-0.665);
	path += max(0.0,40.0-trail*255.0)/12.0;
	path = min(path+0.52*reach,(0.75-trail)*6.1);
	float rim = min(lane,path);
	// Small runners spread out of the larger scallops. Root them in
	// world space so the soil and all three sizes of grass agree.
	float range_m = distance(p,cam_pos.xz);
	if (outside>0.0 && abs(rim)<1.85 && range_m<26.0) {
		float close_up = 1.0-smoothstep(12.0,26.0,range_m);
		float dry = smoothstep(1.08,2.16,hsample(p));
		vec2 bed = mat2(vec2(0.58,0.815),vec2(-0.815,0.58))*p;
		float fingers = vnoise(bed*vec2(2.6,4.1)+cut);
		float chips = vnoise(bed.yx*vec2(9.4,7.8)+fingers);
		float fringe = 0.54*(fingers-0.5)+0.17*(chips-0.5);
		rim += fringe*dry*close_up*(1.0-smoothstep(0.47,1.85,abs(rim)));
		rim = min(rim,min(road-3.37,(0.75-trail)*6.1));
	}
	return vec3(rim,trail,outside);
}

// A dusty outer leaf shares the path hue at its foot and picks up the
// meadow colour towards its tip. Both meshes use this same transition.
float zen_dust(vec3 rim) {
	return rim.z*(1.0-smoothstep(-1.14,1.84,rim.x));
}

vec3 zen_leaf_base(vec3 turf, float dust) {
	vec3 loam = vec3(0.568,0.464,0.384)*mix(vec3(1.0),vec3(0.70,0.88,1.07),night);
	return mix(turf,loam,0.76*dust);
}

float zen_verge_blades(vec3 rim, bool low, float seed, float h) {
	// Stagger the tall blades behind the clover. The wet shelves retain
	// their low cushion profile, even where a trail meets a stream.
	float dry = smoothstep(1.08,2.16,h);
	if (low) {
		float runner = smoothstep(-0.74,0.06,rim.x)*smoothstep(0.73,0.98,seed);
		float low_leaf = smoothstep(-0.61,1.49,rim.x+(seed-0.48)*0.48);
		return max(0.44*runner,mix(smoothstep(-0.28,0.43,rim.x),low_leaf,dry));
	}
	float tall = smoothstep(-0.09,3.09,rim.x+(seed-0.5)*0.91);
	return mix(smoothstep(-0.04,1.24,rim.x),tall,dry);
}

vec3 zen_verge_surface(vec3 rim, vec3 lawn, vec3 soil, vec3 stone, float approach, vec4 detail) {
	// Thread flecks of earth through the turf. Keep the packed centre and
	// the paved approach clear, with no dark outline along the margin.
	float edge = rim.x+0.33*detail.a+0.15*detail.g;
	float shoulder = 1.0-smoothstep(0.06,1.16,abs(edge));
	float grit = smoothstep(0.14,0.41,detail.g+0.47*detail.r);
	vec3 gravel = soil*(0.98+0.14*detail.g+0.10*detail.a)+vec3(0.085,0.074,0.067)*grit;
	float paving = approach*smoothstep(0.18,0.64,rim.y);
	vec3 track = mix(mix(soil,gravel,shoulder),stone,paving);
	float turf_cover = smoothstep(-1.14,1.72,edge);
	turf_cover *= 1.0-smoothstep(0.78,0.95,rim.y);
	return mix(track,lawn,turf_cover);
}
