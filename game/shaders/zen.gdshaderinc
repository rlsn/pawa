#ifndef ZEN_MAP
uniform sampler2D zen_pads : filter_linear, repeat_disable;
#endif
// The same painted washes reach from the radar down to the roots. Offset
// the contours a little with the breeze without striping the slopes by height.
// x = flowering fraction, y = relief for the blades, z = diffuse colour.
vec3 zen_banks(vec2 p, float h) {
	vec2 q = mat2(vec2(0.89,-0.456),vec2(0.456,0.89))*p;
	float bay = vnoise(q*vec2(0.026,0.041));
	float bank = vnoise(q.yx*vec2(0.043,0.027)+9.7);
	vec2 offset = (vec2(bay,bank)-0.5)*12.0;
	float rose = zen_mask(p+offset).b;
	float tufts = vnoise((q+offset*0.18)*vec2(0.31,0.52));
	float swell = vnoise((q+offset)*vec2(0.082,0.135));
	float damp = 1.0-smoothstep(0.65,4.6,h);
	// Only the margins pick up a broken fringe of neighbouring plants.
	rose += 4.0*rose*(1.0-rose)*(0.125*(swell-0.5)+0.065*(tufts-0.5)+0.06*damp);
	float pad = smoothstep(0.14,0.85,mix(swell,tufts,0.39));
	#ifndef ZEN_MAP
	vec2 uv = (p-zen_origin+0.5)/vec2(textureSize(zen_pads,0));
	float gap = textureLod(zen_pads,uv,0.0).r;
	pad = mix(pad,smoothstep(0.012,0.205,gap),0.09+0.71*damp);
	#endif
	return vec3(rose,pad,0.39*bay+0.19*bank+0.42*swell);
}
vec3 zen_turf(vec3 bank) {
	vec3 jade = mix(vec3(0.189,0.387,0.312),vec3(0.366,0.523,0.329),bank.z);
	vec3 pink = mix(vec3(0.615,0.192,0.327),vec3(0.807,0.344,0.437),bank.z);
	// Pick up a cool mint tint before the first blush of petal pink.
	float t = bank.x;
	vec3 leaf = mix(jade,pink,t);
	leaf += mix(vec3(-0.055,0.048,0.006),vec3(0.128,0.038,0.012),t)*4.0*t*(1.0-t);
	return leaf*(0.976+0.048*bank.y);
}
