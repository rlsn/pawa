// The first channel describes a whole drift, the second its taller knots.
// Use the same contours on the soil so the roots remain visible at distance.
vec2 route_tufts(vec2 p, vec4 basin, float road) {
	vec2 q = mat2(vec2(0.85,-0.527),vec2(0.527,0.85))*p;
	float lee = vnoise(q*vec2(0.061,0.108));
	float tuft = vnoise(q*vec2(0.228,0.287)+lee*1.18);
	float fringe = vnoise(q*vec2(0.771,1.26)+tuft*0.83);
	// Broad bare swathes between colonies. Sheltered clumps can grow
	// through dry ground, but paths and the stream always win.
	float bank = 0.46*lee+0.38*tuft+0.16*fringe;
	float shelter = smoothstep(0.08,0.84,basin.b+(0.13*tuft+0.08*fringe-0.105)*min(1.0,basin.b*4.0));
	float strip = 1.0-smoothstep(7.3,14.5,road);
	// Away from roots the open sand should read as a single shape.
	// On each root trail, short grass continues past the last tall tuft.
	float drift = bank+0.045*shelter+0.012*strip;
	float cover = max(smoothstep(0.535,0.696,drift),shelter*(0.96+0.31*fringe));
	float tall = max(smoothstep(0.657,0.800,drift),shelter*shelter*(0.45+0.45*tuft));
	float gaps = smoothstep(0.145,0.61,fringe+0.18*tuft);
	float grow = smoothstep(5.74,7.40,road+tuft-0.5);
	grow *= 1.0-smoothstep(0.041,0.43,basin.g+0.25*basin.g*(tuft-0.5));
	grow *= 1.0-smoothstep(0.075,0.63,basin.a);
	return clamp(vec2(cover*mix(0.35+0.65*gaps,1.0,shelter),tall*(0.24+0.76*gaps))*grow,vec2(0.0),vec2(1.0));
}
