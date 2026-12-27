// The contact shadows, moss and short blades share a single footprint.
// Only the vertex stage reads the regional images on WebGL.
uniform vec2 seep_origin;
uniform vec2 seep_size;
vec3 sector_field(vec2 p) {
	if (any(lessThan(p,seep_origin)) || any(greaterThan(p,seep_origin+seep_size))) return vec3(0.0);
	vec2 uv = ((p+1280.0)*0.25+0.5)/vec2(textureSize(geology,0));
	float region = textureLod(geology,uv,2.72).g;
	if (region<=0.0) return vec3(0.0);
	vec2 q = (max((p-seep_origin)*0.5,vec2(0.0))+vec2(656.5,0.5))/vec2(textureSize(geology,0));
	return vec3(region,textureLod(geology,q,0.0).rg);
}

vec3 brine_mat(vec2 p, float h, vec3 field, float road) {
	// Long drifts of grass separated by open patches of mineral clay.
	vec2 flow = mat2(vec2(0.94,-0.342),vec2(0.342,0.94))*p;
	float fan = vnoise(flow*vec2(0.062,0.116));
	float wisp = vnoise(flow*vec2(0.13,0.26)+fan*1.34);
	float grade = 0.72*fan+0.28*wisp+0.27*field.z;
	float green = smoothstep(0.385,0.67,grade)*smoothstep(0.18,0.71,h)*smoothstep(5.06,7.71,road+1.23*(fan-0.5));
	return vec3(green,fan,wisp);
}

vec3 brine_color(vec3 mat, vec3 field) {
	vec3 peat = mix(vec3(0.207,0.268,0.193),vec3(0.235,0.363,0.173),mat.x);
	vec3 lime = mix(vec3(0.353,0.461,0.163),vec3(0.527,0.576,0.207),smoothstep(0.48,0.88,mat.z));
	vec3 matting = mix(peat,lime,smoothstep(0.49,0.91,mat.y+field.z*0.149));
	return mix(matting,vec3(0.107,0.203,0.166),0.74*field.y);
}
