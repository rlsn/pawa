#include "route_grass.gdshaderinc"
uniform sampler2D rubble_shade : filter_linear, repeat_disable;
// Rut edges, exposed shale and dust share the orientation of the valley.
// The road distance is the same field that the driving and map code use.
vec3 highway_surface(vec3 pos, vec3 n, vec4 area, float d, vec4 tile, float relief, float big, float fine) {
	vec2 p = pos.xz;
	vec2 wind = mat2(vec2(0.94,-0.34),vec2(0.34,0.94))*p;
	float drift = vnoise(wind*vec2(0.025,0.064)+big*0.42);
	float seam = vnoise(wind*vec2(0.108,0.33)+drift*2.6);
	float salt = smoothstep(0.08,0.92,0.68*drift+0.24*big+0.08*seam);
	vec3 clay = mix(vec3(0.623,0.383,0.192),vec3(0.881,0.637,0.348),salt);
	// Only shallow washes and the transition into adjacent regions use
	// a grade tint. Cliff strata belong to the actual rock meshes.
	float wall = smoothstep(0.085,0.40,1.0-n.y+0.035*(seam-0.5));
	vec3 rock = mix(vec3(0.472,0.304,0.212),vec3(0.812,0.543,0.258),0.61*big+0.39*seam);
	rock *= 0.93+0.12*seam+0.17*relief;
	float foot = smoothstep(0.09,0.93,area.b*(0.87+0.24*seam));
	float crust = smoothstep(0.58,0.83,0.6*big+0.31*seam+0.09*fine);
	// Exposed clay splits at the edge of older plates, with a sunlit
	// sliver along the high side. Fade the hairline before it shimmers.
	float nearby = 1.0-smoothstep(0.018,0.11,length(fwidth(p)));
	float broken = vnoise(wind*vec2(0.58,0.91)+vec2(seam,big)+tile.ba*0.092);
	float split = broken+0.076*tile.g+0.119*tile.a+0.097*tile.r-0.48;
	float open = smoothstep(0.51,0.78,0.57*seam+0.33*fine+0.10*tile.a)*nearby;
	// Wind scours the flat floor clean. Gravel and erosion collect at
	// the foot of the walls and along the folded edges of the shelves.
	float rubble = max(wall,max(foot*0.76,crust*smoothstep(0.013,0.18,1.0-n.y)));
	open *= rubble;
	float tear = 1.0-smoothstep(0.003,0.025,abs(split));
	float lip = 1.0-smoothstep(0.0,0.04,abs(split-0.046));
	float grain = (0.23*tile.a+0.54*tile.g+0.22*tile.r+0.14*tile.b)*(0.34+0.55*rubble);
	clay *= 0.945+0.035*fine+0.068*seam+grain+open*(0.135*lip-0.38*tear);
	// Pale sand fans out below the scarps, collecting in shallow washes.
	// Break the margin with the finer grain only where it meets the clay.
	float fan = smoothstep(0.33,0.68,0.58*drift+0.33*seam+0.09*big+0.043*tile.g);
	fan *= (1.0-smoothstep(0.032,0.22,1.0-n.y))*(1.0-0.85*foot);
	clay = mix(clay,vec3(0.916,0.702,0.411)*(0.92+0.12*big+0.044*fine+0.63*grain),fan*0.72);
	clay = mix(clay,rock,max(wall,0.19*crust*rubble));
	clay = mix(clay,vec3(0.495,0.298,0.157)*(0.88+0.26*seam+grain),foot*0.58);
	float path = trail_edge(p,area.g)+0.05*tile.a+0.05*tile.g;
	vec3 sand = mix(vec3(0.686,0.467,0.232),vec3(0.831,0.619,0.335),drift*0.87+fine*0.13);
	sand *= 0.981+0.040*big+0.61*grain;
	clay = mix(clay,sand,smoothstep(0.19,0.84,path)*0.86);
	float grit = vnoise(p*0.38+big)+0.27*tile.a;
	float edge = d + smoothstep(4.4,5.9,d)*(0.77*(grit-0.5)+0.52*tile.g);
	float shoulder = 1.0-smoothstep(5.0,8.9,edge+1.54*(seam-0.5));
	clay = mix(clay,sand,shoulder*0.78);
	vec2 uv = (p-route_origin)/vec2(textureSize(route_field,0));
	vec2 imprints = textureLod(rubble_shade,uv,0.0).rg;
	float speck = smoothstep(0.01,0.34,imprints.r+0.14*tile.a)*imprints.r;
	vec3 oxide = mix(vec3(0.635,0.378,0.178),vec3(0.381,0.213,0.135),speck);
	clay = mix(clay,oxide*(0.93+0.11*seam+0.65*grain),0.62*sqrt(imprints.r));
	clay *= 1.0-speck*0.23;
	// The grass field handles distant meadows. Actual tufts leave a
	// second, tighter footprint that also follows individual young shoots.
	vec2 stand = route_tufts(p,area,d);
	float mat = max(0.86*stand.x,imprints.g);
	float broken_edge = 0.37*(broken-0.5)+0.34*tile.g+0.24*tile.a;
	float skirt = smoothstep(0.075,0.86,mat+broken_edge*min(1.0,mat*3.2));
	float core = smoothstep(0.22,0.98,imprints.g+0.26*stand.y+0.29*tile.a);
	vec3 duff = mix(vec3(0.546,0.450,0.255),vec3(0.395,0.371,0.219),skirt);
	duff = mix(duff,vec3(0.339,0.322,0.193),core);
	duff *= 0.876+0.16*fine+0.11*seam+grain+0.15*tile.a+0.087*(broken-0.5);
	clay = mix(clay,duff,skirt*(0.81+0.17*core)*(1.0-wall));
	// Asphalt polished by two tracks on each side. Leave the edge stripe
	// interrupted by small drifts and worn paint rather than a solid outline.
	float tracks = abs(abs(d-2.48)-0.83);
	float wear = 1.0-smoothstep(0.09,0.49,tracks+0.055*tile.r);
	vec3 tar = mix(vec3(0.171,0.148,0.160),vec3(0.286,0.258,0.238),0.48*big+0.22*fine+0.30*drift);
	tar *= 1.0-0.092*wear+0.13*tile.g+0.08*tile.a;
	float paint = smoothstep(0.12,0.58,0.35*big+0.22*grit+0.43*fine+0.32*tile.g);
	float span = clamp(0.5*fwidth(d),0.0,1.0);
	float fog_line = (1.0-smoothstep(0.045-span,0.154+span,abs(d-4.57)))*(1.0-smoothstep(0.10,0.45,span));
	tar = mix(tar,vec3(0.791,0.699,0.552),fog_line*paint*0.74);
	float golden = (1.0-smoothstep(0.10-span,0.24+span,d))*(1.0-smoothstep(0.24,0.86,span));
	tar = mix(tar,vec3(0.97,0.658,0.219),golden*paint);
	float dust = smoothstep(3.35,5.49,edge+2.68*(seam-0.56)+0.49*tile.a);
	tar = mix(tar,sand,0.69*dust);
	// Long pools of light cross both the rock and asphalt. Keep the
	// brush strokes broad, with a shorter, sharper edge on the lee side.
	float pool = vnoise(wind*vec2(0.026,0.052)+0.14*seam+vec2(0.003,0.005)*gt);
	vec3 sun = mix(vec3(0.786,0.822,0.967),vec3(1.04,1.05,1.03),smoothstep(0.28,0.45,pool));
	return mix(clay,tar,1.0-smoothstep(4.97,5.56,edge))*mix(vec3(1.0),sun,(1.0-night)*(1.0-wet));
}
