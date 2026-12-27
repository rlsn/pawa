// GBA stay identical to the map's trail, rock and encounter masks.
// Both the soil and four nested blade layers use this same root footprint.
vec4 rust_field(vec2 p) {
	vec2 uv = (p-waste_origin)/vec2(textureSize(waste_field,0));
	if (min(uv.x,uv.y)<0.0 || max(uv.x,uv.y)>=1.0) return vec4(0.0);
	return textureLod(waste_field,uv,0.0);
}

// Erosion works in from either shoulder. Reserve the full dry centre even
// on a tight bend or at a junction. The blades and soil share this edge.
float rust_verge(vec2 p, float road, float path, float pool, float pad) {
	float bank = vnoise(p*vec2(0.109,0.136)+vec2(4.6,-1.1));
	float notch = 2.55*(bank-0.5)+1.96*(pool-0.5)+1.08*(pad-0.5);
	float lane = smoothstep(1.25,6.19,road+notch*smoothstep(1.28,3.95,road));
	// Path is a parabolic falloff painted from the centre. Multiply the
	// erosion by a shoulder mask so stray white spots never appear off-trail.
	float margin = smoothstep(0.0,0.18,path)*(1.0-smoothstep(0.59,0.91,path));
	float spur = 1.0-smoothstep(0.042,0.943,path-0.26*notch*margin);
	return min(lane,spur);
}

// x continuous moss cover, y hummock profile, z nap, w eroded shoulder.
vec4 rust_cover(vec2 p, float h, float road, vec4 area) {
	vec2 across = mat2(vec2(0.86,-0.51),vec2(0.51,0.86))*p;
	float pool = vnoise(across*vec2(0.207,0.38)+area.r*2.4);
	float pad = vnoise(p*vec2(1.02,1.39)+pool*1.9);
	float tuft = vnoise(across*vec2(3.41,4.85)+pad*0.87);
	float moisture = 0.68*area.r+0.17*pool+0.10*pad+0.05*tuft;
	float mat = smoothstep(0.332,0.535,moisture);
	float verge = rust_verge(p,road,area.g,pool,pad);
	float free = (1.0-smoothstep(0.24,0.79,area.b))*(1.0-smoothstep(0.13,0.72,area.a));
	float loft = smoothstep(0.17,0.84,pad*0.55+pool*0.29+tuft*0.16);
	return vec4(mat*smoothstep(0.26,1.0,verge)*free*smoothstep(0.8,2.26,h),loft,tuft,verge);
}

vec3 cushion(vec2 p, float h, float road, vec4 area) {
	return rust_cover(p,h,road,area).xyz;
}

vec3 felt_colour(vec3 pile, float moisture) {
	float tint = smoothstep(0.26,0.83,0.70*moisture+0.30*pile.y);
	vec3 mat = mix(vec3(0.311,0.101,0.111),vec3(0.504,0.170,0.083),tint);
	return mat*(0.974+0.052*pile.z);
}
