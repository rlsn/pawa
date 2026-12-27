shader_type spatial;
render_mode specular_disabled;
#include "toon.gdshaderinc"

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 pos;
varying vec3 face;

void vertex() {
	pos = VERTEX;
	face = abs(NORMAL);
}

// Distances to two painted stencils. Coordinates follow the circumference
// of the tower rather than a flat sign floating over its sloping wall.
float stencil(vec2 p) {
	vec2 v = abs(p + vec2(1.73,0.0));
	float hoop = max(max(v.x-1.44,v.y-2.45),0.76*v.x+0.65*v.y-2.25);
	hoop = max(hoop,-hoop-0.77);
	hoop = max(hoop,0.10-abs(p.y+0.64));
	float lid = max(abs(p.x-1.67)-1.44,abs(p.y-2.06)-0.39);
	float stroke = max(abs(p.x-1.75-0.43*p.y)-0.46,abs(p.y)-2.45);
	float d = min(hoop,min(lid,stroke));
	float aa = max(0.015,0.6*fwidth(d));
	return 1.0-smoothstep(-aa,aa,d);
}

void fragment() {
	vec2 uv = face.y>0.72 ? pos.xz : vec2(face.x>face.z ? pos.z : pos.x,pos.y);
	vec4 brush = texture(grain,uv*vec2(0.033,0.057))-0.5;
	float finish = COLOR.a;
	vec3 paint = COLOR.rgb;
	vec3 light = vec3(0.0);
	if (finish<0.14) {
		// Match the coolant lamps to the effluent, leaving red beacons alone.
		if (paint.g>paint.r) paint = mix(paint,vec3(0.73,0.91,0.17),0.83);
		float pulse = finish<0.025 ? 1.0 : 0.43+0.94*smoothstep(0.68,0.97,sin(4.6*gt));
		light = paint*(0.57+1.36*night)*pulse;
	} else if (finish<0.30) {
		paint = mix(vec3(0.265,0.419,0.49),paint,stripes((uv.x-0.71*uv.y)*0.65));
	} else if (finish<0.5) {
		// A cool ceramic wash in the lower courses and a warm shoulder.
		float angle = atan(pos.z,-pos.x);
		float y = pos.y;
		float tide = 1.0-smoothstep(9.0,23.0,y+0.8*sin(3.0*angle)+1.35*brush.a);
		paint = mix(paint,vec3(0.596,0.696,0.423),tide);
		float belt = y+1.03*sin(angle*2.0)-26.55;
		float line = 1.0-smoothstep(0.115,0.22,abs(belt+5.32));
		float stripe = max(line,1.0-smoothstep(4.32,4.45,abs(belt)));
		bool numbered = finish<0.42;
		vec3 enamel = numbered ? vec3(0.244,0.407,0.273) : vec3(0.405,0.535,0.331);
		paint = mix(paint,enamel,stripe);
		float arc = y-10.7-0.84*cos(8.0*angle);
		paint = mix(paint,vec3(0.413,0.56,0.296),1.0-smoothstep(-0.08,0.08,arc));
		paint = mix(paint,vec3(0.97,0.80,0.49),1.0-smoothstep(0.09,0.18,abs(arc-0.28)));
		if (numbered) {
			float offset = mod(angle+0.785398,1.570796)-0.785398;
			float mark = stencil(vec2(offset*10.2,y-26.55));
			paint = mix(paint,vec3(1.0,0.91,0.66),mark);
		}
	} else if (finish<0.68) {
		paint *= 0.977+0.032*stripes(uv.y*0.31);
	} else if (finish<0.86) {
		paint *= 0.952+0.052*stripes(uv.x*1.56);
	}
	paint *= 1.0+0.055*brush.a+0.046*brush.b-0.075*wet;
	// Sky bounce is a broad, coloured reflection on enamel.
	float sky = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),2.2);
	paint = mix(paint,mix(vec3(0.924,0.931,0.718),vec3(0.65,0.79,0.837),night),0.21*sky);
	ALBEDO = paint;
	EMISSION = light;
	ROUGHNESS = 0.97;
}

void light() {
	float n = dot(NORMAL,LIGHT);
	float band = 0.28*smoothstep(-0.26,0.24,n)+0.72*max(n,0.0);
	vec3 bounce = vec3(0.112,0.144,0.181)*(1.0-0.53*band);
	DIFFUSE_LIGHT += (bounce+0.83*band*ATTENUATION)*LIGHT_COLOR*0.3183;
}
