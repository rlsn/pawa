// R: snow, G: sulphur basins, B: basalt, A: 404 terraces. Use mip levels
// for the regional colour wash and the original cells for the lava edge.
uniform sampler2D geology : filter_linear_mipmap, repeat_disable;
uniform float lava_line;

// A bilinear sample of the unsigned road distance loses its minimum when
// the centre falls between two texels. Across the normal, opposite shoulder
// distances differ by twice the offset. Use the better of the two axes.
float road_centre(vec2 p, float d) {
	if (d >= 1.55) return d;
	vec2 across = vec2(2.5,0.0);
	vec2 plus = vec2(mapsample(p+across).a,mapsample(p+across.yx).a);
	vec2 minus = vec2(mapsample(p-across).a,mapsample(p-across.yx).a);
	// The larger sum crosses more of the road. Ignore the tangential
	// difference on a bend, where it can punch a hole in the centre line.
	vec2 span = plus+minus;
	vec2 offset = abs(plus-minus)*12.0;
	float centre = mix(offset.y,offset.x,smoothstep(-0.042,0.042,span.x-span.y));
	return mix(min(d,centre),d,smoothstep(1.08,1.55,d));
}

// Snow collects on shelves and on the lee side of ribs. Carry tilted mineral
// bands across the steep faces in elevation so the snow itself stays smooth.
vec3 snowfield(vec3 p, vec3 n, vec4 grain, float wall, float bank) {
	vec2 wind = mat2(vec2(0.86,0.51),vec2(-0.51,0.86))*p.xz;
	float tilt = dot(n.xz,vec2(0.86,-0.51));
	float drift = vnoise(wind*vec2(0.050,0.23)+1.32*bank);
	float ice = smoothstep(0.14,0.88,0.59*bank+0.41*drift+tilt*0.20);
	vec3 powder = mix(vec3(0.594,0.690,0.818),vec3(0.78,0.858,0.939),ice);
	powder *= 0.985+0.08*grain.a+0.12*grain.g+0.045*(drift-0.5);
	float level = p.y*0.096+wind.x*0.053+0.63*bank+wall*0.28;
	float ledge = vnoise(vec2(wind.x*0.072,level+0.22*drift));
	float seam = vnoise(vec2(wind.x*0.29+0.94*drift,level*3.7+ledge*1.41));
	vec3 slate = mix(vec3(0.235,0.301,0.388),vec3(0.483,0.568,0.667),0.68*ledge+0.32*seam);
	slate *= 0.88+0.19*bank+0.43*wall;
	float hold = n.y+0.23*(bank-0.5)+0.115*(seam-0.5)-0.072*tilt+0.15*(ledge-0.5);
	return mix(slate,powder,smoothstep(0.31,0.70,hold));
}

// Dry flats are pale mineral clay. Only the thin band beside standing
// water carries the pine-green slick and its lemon-coloured tide line.
vec3 sulphur(vec3 p, vec3 n, vec4 grain, vec3 mat, vec3 turf, float contact, float road) {
	vec2 flow = mat2(vec2(0.94,-0.342),vec2(0.342,0.94))*p.xz;
	float wash = vnoise(flow*vec2(0.082,0.15)+mat.y*1.35);
	float stroke = vnoise(flow*vec2(0.29,0.88)+wash);
	float tone = 0.62*wash+0.31*mat.y+0.07*stroke;
	vec3 clay = mix(vec3(0.243,0.259,0.228),vec3(0.425,0.420,0.331),smoothstep(0.18,0.86,tone));
	clay += vec3(0.023,0.022,0.014)*(smoothstep(0.46,0.60,tone+0.09*grain.a)-0.5);
	clay *= 0.985+0.03*stroke+0.082*grain.g+0.046*grain.a;
	float h = p.y+0.15*(stroke-0.5)+0.08*grain.g;
	float shore = 1.0-smoothstep(0.08,0.89,h);
	float salt = 1.0-smoothstep(0.038,0.21,abs(h-0.23));
	vec3 shelf = mix(vec3(0.119,0.218,0.192),vec3(0.346,0.404,0.191),wash);
	shelf += vec3(0.234,0.184,0.034)*salt;
	clay = mix(clay,shelf,shore);
	clay = mix(clay,vec3(0.214,0.258,0.150),0.69*contact);
	float nap = mat.x+(0.24*grain.a+0.16*(stroke-0.5))*4.0*mat.x*(1.0-mat.x);
	vec3 sward = turf*(1.0+0.061*grain.g+0.035*grain.a);
	vec3 bank = mix(clay,sward,smoothstep(0.05,0.89,nap)*smoothstep(0.57,0.95,n.y));
	float edge = road+0.75*(mat.z-0.5)+0.21*grain.a+0.26*(wash-0.5);
	vec3 lane = mix(vec3(0.303,0.319,0.364),vec3(0.435,0.437,0.457),tone);
	lane *= 0.989+0.022*stroke+0.039*grain.g+0.053*grain.a;
	lane *= 1.0-0.044*(1.0-smoothstep(0.11,0.61,abs(abs(road-2.43)-0.77)));
	return mix(lane,bank,smoothstep(4.19,6.33,edge));
}

vec3 basalt(vec3 p, vec3 n, vec4 grain, float wall, float bank) {
	// Ropy lava breaks up into dark blocks as it cools. The thin oxidised
	// edges are matte, reserving emission for actual damaging ground.
	float bed = p.y*0.31+dot(p.xz,vec2(0.064,0.035))+bank*0.8+wall*0.33;
	float fold = vnoise(vec2(dot(p.xz,vec2(0.13,-0.14)),bed*0.75));
	float chips = vnoise(p.xz*vec2(0.41,0.79)+vec2(0.27,0.035)*p.y+1.73*fold+wall*0.34);
	float joint = abs(0.42*chips+0.38*fold+0.20*bank+0.136*grain.g+0.096*wall-0.43);
	float edge = (1.0-smoothstep(0.006,0.038,joint))*(1.0-smoothstep(0.055,0.19,fwidth(joint)));
	float cinder = smoothstep(0.16,0.84,0.43*bank+0.35*fold+0.22*chips+0.12*grain.g);
	vec3 ash = mix(vec3(0.132,0.119,0.137),vec3(0.256,0.163,0.152),cinder);
	ash *= 0.85+0.14*chips+0.15*n.y+0.62*wall+0.14*grain.a-0.12*edge*fold;
	float heat = 1.0-smoothstep(lava_line,lava_line+2.7,p.y);
	return ash+vec3(0.33,0.061,0.007)*heat*(0.43+0.68*edge);
}
