shader_type spatial;
render_mode specular_disabled, cull_disabled;
#include "toon.gdshaderinc"
#include "height.gdshaderinc"
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 local;
varying vec3 world;

void vertex() {
	// Ballistic flecks of spray. Each fleck moves as a whole.
	if (COLOR.r>0.8) {
		float t = fract(gt*(1.11+0.61*COLOR.g)+COLOR.b);
		float angle = 6.28318*COLOR.g;
		VERTEX.xz += vec2(cos(angle),sin(angle))*t*(0.53+COLOR.b);
		VERTEX.y += 4.0*t*(1.0-t)*(0.25+0.55*COLOR.g);
	} else if (COLOR.r>0.25) {
		float t = VERTEX.y*3.5+gt*12.1;
		float churn = 0.065*smoothstep(-2.18,-0.58,VERTEX.z);
		VERTEX.xz += churn*vec2(sin(t+3.0*VERTEX.x),cos(t-1.43*VERTEX.x));
	}
	local = VERTEX;
	world = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}

void fragment() {
	vec3 sludge = vec3(0.203,0.286,0.064);
	vec3 acid = vec3(0.725,0.90,0.088);
	vec3 foam = vec3(0.916,0.953,0.416);
	vec3 ink = foam;
	float glow = 0.137+0.158*night;
	if (COLOR.r<0.25) {
		// This level surface ends at the real bank. Leave a thin, broken
		// sulphur line on top of a band of darker, waterlogged silt.
		vec2 p = local.xz;
		vec4 fleck = texture(grain,p*0.27)-0.5;
		float depth = world.y-hsample(world.xz);
		float d = min(length(p+vec2(3.72,0.0)),length(p-vec2(4.64,0.0)));
		float drift = vnoise(p*vec2(0.74,1.23)-vec2(gt*0.24,gt*0.09));
		float wave = sin(8.3*d-gt*6.45+2.7*drift+0.81*fleck.g);
		float skirt = 1.0-smoothstep(0.30,3.71,d);
		float wash = smoothstep(0.03,0.18,depth+0.06*fleck.a);
		float scum = smoothstep(0.61,0.87,0.53*drift+0.19*fleck.g+0.48*skirt+0.29*wave*skirt);
		ink = mix(sludge,acid,clamp(0.29*drift+0.14*fleck.b+0.36*skirt,0.0,1.0));
		ink = mix(ink,foam,max(scum,0.82*(1.0-smoothstep(0.32,0.91,d+0.51*fleck.a))));
		ink = mix(vec3(0.205,0.245,0.104),ink,wash);
		float edge = 1.0-smoothstep(0.008,0.035,abs(depth-0.06+0.17*fleck.a));
		ink = mix(ink,vec3(0.73,0.746,0.18),0.77*edge*drift);
		glow = wash*(0.086+0.17*skirt+0.07*scum);
	} else if (COLOR.r<0.8) {
		vec2 flow = vec2(local.x*1.64,local.z-local.y*0.57-gt*3.95);
		float seam = vnoise(flow*vec2(4.6,0.72));
		float froth = vnoise(flow*vec2(3.8,1.6)+0.25*seam);
		ink = mix(sludge,acid,0.16+0.79*smoothstep(0.10,0.90,seam));
		ink = mix(ink,foam,smoothstep(0.66,0.89,froth+0.13*seam));
		glow *= 0.61+0.62*seam;
	}
	ALBEDO = ink;
	EMISSION = ink*glow*(1.0+0.52*night);
	ROUGHNESS = 0.42;
}

void light() {
	DIFFUSE_LIGHT += (0.11+0.73*max(dot(NORMAL,LIGHT),0.0)*ATTENUATION)*LIGHT_COLOR*0.3183;
}
