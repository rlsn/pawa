shader_type spatial;
render_mode specular_disabled;
#include "toon.gdshaderinc"
#include "height.gdshaderinc"
#include "prop_fade.gdshaderinc"

uniform sampler2D mineral : filter_linear_mipmap, repeat_enable;
varying vec3 rock_pos;
varying vec3 rock_normal;

void vertex() {
	show_range = prop_range(MODEL_MATRIX[3].xyz,INSTANCE_CUSTOM.x,vec2(0.0));
	rock_pos = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	rock_normal = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	if (show_range.y<=show_range.x) VERTEX=vec3(0.0);
}

// Perturb the view-space normal with a world-space height field. This
// keeps the rough lip on the same side of a crack across projection seams.
vec3 rock_relief(vec3 point, vec3 n, float height) {
	vec3 dx = dFdx(point);
	vec3 dy = dFdy(point);
	vec3 u = cross(dy,n);
	vec3 v = cross(n,dx);
	float det = dot(dx,u);
	vec3 grad = sign(det)*(u*dFdx(height)+v*dFdy(height));
	return normalize(n-grad/max(max(abs(det),0.000001),1.7*length(grad)));
}

vec3 sandstone(vec3 p, vec3 n, vec3 pigment, out float relief) {
	vec3 weight = n*n;
	weight *= weight;
	weight /= max(dot(weight,vec3(1.0)),0.001);
	vec4 grain = texture(mineral,p.zy/17.0)*weight.x
			+ texture(mineral,p.xz/17.0)*weight.y
			+ texture(mineral,p.xy/17.0)*weight.z-0.5;
	float high = smoothstep(0.19,0.88,n.y);
	float dist = distance(cam_pos,p);
	float detail = 1.0-smoothstep(22.0,93.0,dist);

	// Sparse, almost straight joints part the face in two directions.
	// Stop each slit at a bed boundary and pick out only its dry edge.
	float flow = vnoise(p.xz*0.117);
	float level = p.y+dot(p.xz,vec2(0.033,-0.046))+flow*0.52;
	float run = dot(p.xz,vec2(0.81,0.59))+flow*0.36;
	float wash = vnoise(vec2(run*0.123,level*0.25));
	float turn = vnoise(vec2(run*0.31,level*0.47)+9.71);
	float column = dot(p.xz,vec2(-0.238,0.161))+p.y*0.027+flow*0.183;
	column += 0.054*abs(turn-0.53)+0.029*grain.r;
	float fracture = fract(column)-0.5;
	float width = max(0.003,fwidth(column)*0.65);
	float worn = smoothstep(0.51,0.72,turn*0.46+wash*0.54+0.13*grain.a);
	worn *= (1.0-smoothstep(0.009,0.041,width))*(1.0-high);
	float crack = worn*(1.0-smoothstep(0.001,0.006+width,abs(fracture)));
	float rim = worn*(1.0-smoothstep(0.001,0.008+width,abs(fracture-0.012)));

	// The cap, scarp and soffit already carry distinct pigments in
	// the mesh. Broken strokes of ochre stay subordinate to those planes.
	float vein = vnoise(vec2(run*0.21,level*0.88+0.12*turn+grain.a*0.12));
	float bed = vnoise(vec2(run*0.46,level*2.84+0.48*vein+0.15*grain.g));
	float chip = texture(mineral,vec2(run*0.062,level*0.15)+0.006*grain.ba).g-0.5;
	float course = level*0.67+0.095*wash+0.075*turn+0.062*chip;
	float parting = fract(course)-0.5;
	float lens = smoothstep(0.43,0.78,0.45*turn+0.55*bed+0.34*grain.b);
	lens *= (1.0-smoothstep(0.05,0.23,fwidth(course)))*(1.0-high);
	float seam = (1.0-smoothstep(0.005,0.035,abs(parting)))*lens;
	float shelf = (1.0-smoothstep(0.009,0.062,abs(parting-0.052)))*lens;
	float flake = smoothstep(0.53,0.77,bed+0.47*grain.b+0.87*chip);
	float plane = smoothstep(0.42,0.62,0.52*flow+0.48*turn);
	float recess = max(0.89*crack,0.67*seam)*detail;
	float variation = 0.957+0.084*(wash-0.5)+0.094*(plane-0.5)+0.085*(vein-0.5);
	variation += (0.153*grain.g+0.138*grain.a+0.080*grain.r+0.26*chip+0.093*(bed-0.5)+0.079*(flake-0.5))*detail;
	vec3 stone = pigment*variation;
	float stain = smoothstep(0.53,0.61,vein*0.6+0.4*turn+grain.g*0.13);
	stone += mix(vec3(-0.024,-0.019,0.006),vec3(0.038,0.027,0.010),stain)*(1.0-high);
	stone *= mix(vec3(1.0),vec3(0.48,0.42,0.53),recess);
	stone += vec3(0.148,0.116,0.063)*(rim+0.56*shelf)*detail;
	// Windblown pale sand collects on flatter shelves, with a cool
	// reflected violet cast in the receding walls across the valley.
	stone = mix(stone,vec3(0.972,0.779,0.432)*variation,high*(0.22+0.16*plane));
	float above = p.y-hsample(p.xz);
	float toe = smoothstep(0.0,0.63+1.18*flow,above+grain.g*0.25);
	float grit = 1.0-smoothstep(0.08,0.75+1.15*flow,above+0.49*grain.a+0.43*grain.g);
	stone = mix(stone,vec3(0.737,0.452,0.234)*(0.95+grain.a*0.44),grit*(0.33+0.23*plane));
	stone *= mix(vec3(0.65,0.56,0.69),vec3(1.0),toe);
	stone = mix(stone,stone*vec3(0.76,0.89,1.12)+vec3(0.025,0.037,0.113),smoothstep(52.0,185.0,dist));
	relief = 0.014*grain.g+0.017*grain.b+0.019*rim-0.032*recess+0.018*chip;
	relief += (1.0-high)*(0.008*vein+0.014*plane+0.022*bed+0.009*flake+0.011*shelf);
	relief *= detail*0.42;
	return stone;
}

void fragment() {
	if (prop_hidden(FRAGCOORD.xy,show_range)) discard;
	vec3 n = normalize(rock_normal);
	vec3 stone;
	// The small indexed gravel meshes carry alpha 1. All larger beds
	// use 0.98. Avoid terrain reads and fracture noise on tiny stones.
	if (COLOR.a>0.992) {
		vec3 face = normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
		if (dot(face,NORMAL)<0.0) face = -face;
		NORMAL = normalize(mix(NORMAL,face,0.71));
		stone = COLOR.rgb*(0.81+0.29*smoothstep(0.34,0.83,n.y));
	} else {
		float relief;
		stone = sandstone(rock_pos,n,COLOR.rgb,relief);
		NORMAL = rock_relief(VERTEX,NORMAL,relief);
	}
	ALBEDO = max(stone,vec3(0.008))*(1.0-0.16*wet);
	ROUGHNESS = 1.0;
}

void light() {
	float facing = dot(NORMAL,LIGHT);
	float sun = 0.62*smoothstep(-0.025,0.16,facing)+0.38*smoothstep(0.42,0.69,facing);
	float lip = pow(clamp(1.0-dot(NORMAL,VIEW),0.0,1.0),3.0);
	vec3 warm = vec3(0.86,0.81,0.71)+vec3(0.086,0.066,0.034)*lip;
	DIFFUSE_LIGHT += (vec3(0.050,0.080,0.147)+sun*warm*ATTENUATION)*LIGHT_COLOR*0.3183;
}
