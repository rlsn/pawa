shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "toon.gdshaderinc"
#include "height.gdshaderinc"
#include "springs.gdshaderinc"
#include "zen.gdshaderinc"

uniform sampler2D tuft_mask : filter_linear_mipmap, repeat_disable;
uniform float grid = 96.0;
varying vec3 grass_colour;
varying float light_amount;

// One world-locked root per jittered cell. Turn the fans towards the
// viewer's position, so rotating in place doesn't rotate the hillside.
void vertex() {
	float span = grid>80.0 ? 174.0 : 150.0;
	float id = float(INSTANCE_ID);
	vec2 cell = (vec2(mod(id,grid),floor(id/grid))+INSTANCE_CUSTOM.xy)/grid;
	vec2 centre = cam_pos.xz-INV_VIEW_MATRIX[2].xz*16.0;
	vec2 local = mod(cell*span-centre,span)-span*0.5;
	vec2 root = centre+local;
	vec2 to_eye = cam_pos.xz-root;
	float d = length(to_eye);
	float seed = INSTANCE_CUSTOM.z;
	float rank = INSTANCE_CUSTOM.w;
	float edge = max(abs(local.x),abs(local.y))/span;
	// Two long, overlapping fades. Never move a visible root at a wrap.
	float fade = (1.0-smoothstep(0.39,0.498,edge))*smoothstep(9.0+seed*6.0,20.0+rank*7.0,d);
	fade *= 1.0-smoothstep(span*(0.245+0.10*rank),span*(0.484+0.085*seed),d);
	vec3 point = vec3(root.x,-32.0,root.y);
	grass_colour = vec3(0.0);
	light_amount = 0.0;
	// Skip the height and planting lookups behind the camera. Keep a
	// margin for both ends of a fan and for views straight down.
	if (fade>0.001 && dot(INV_VIEW_MATRIX[2].xz,to_eye)>-2.0-abs(INV_VIEW_MATRIX[2].y)*d) {
		vec4 bed = zen_mask(root);
		float road = mapsample(root).a*24.0;
		float space = smoothstep(0.03,0.88,bed.r)*(1.0-smoothstep(0.10,0.48,bed.g));
		space *= (1.0-smoothstep(0.12,0.94,bed.a))*smoothstep(4.7,7.3,road);
		if (space>0.001) {
			float h = hsample(root);
			vec3 bank = zen_banks(root,h);
			float stand = on_marble(root,h) ? 0.0 : fade*space*smoothstep(0.15,0.93,h);
			float up = 1.0-UV.y;
			// Vary the angle of each fan to break parallel rows seen from above.
			float twist = (INSTANCE_CUSTOM.x-0.5)*1.20;
			vec2 side = (vec2(-to_eye.y,to_eye.x)*sqrt(1.0-twist*twist)+to_eye*twist)/d;
			float width = (1.64+0.91*rank)*smoothstep(0.0,0.70,stand);
			vec2 q = root+side*(UV.x-0.5)*width;
			// Seat both ends in the same height field as the terrain. Bury
			// the base a little to cover the crease between two triangles.
			float ground = hsample(q);
			float gust = sin(dot(root,vec2(0.32,0.19))-gt*1.8+bank.y*2.5);
			float loft = (0.74+0.38*bank.y)*(0.75+0.42*seed)*(0.935+0.065*gust);
			loft *= mix(0.73,1.0,smoothstep(0.16,3.4,h));
			float height = loft*stand*(1.72-0.72*stand);
			q += vec2(0.12+0.12*gust,0.057*gust)*up*height;
			point = vec3(q.x,ground-0.11+up*(height+0.11),q.y);
			UV = vec2(0.5*(mix(UV.x,1.0-UV.x,step(0.5,seed))+step(0.5,rank)),up);
			// Match both night tints applied by pasture(), including dusk.
			vec3 turf = zen_turf(bank)*mix(vec3(1.0),vec3(1.07,1.08,1.035),night);
			turf *= mix(vec3(1.0),vec3(0.70,0.88,1.07),night);
			light_amount = (0.45+0.55*stand)*(0.86+0.14*gust);
			grass_colour = turf+vec3(0.077,0.075,0.067)*light_amount*(up-0.17);
		}
	}
	VERTEX = point;
	NORMAL = vec3(0.0,1.0,0.0);
}

void fragment() {
	vec2 cut = texture(tuft_mask,UV).rg;
	if (cut.r<0.41) discard;
	float brush = cut.g/cut.r-0.56;
	ALBEDO = (grass_colour+vec3(0.105,0.103,0.09)*brush*light_amount)*(1.0-wet*0.25);
	NORMAL = normalize((VIEW_MATRIX*vec4(0.0,1.0,0.0,0.0)).xyz);
	ROUGHNESS = 1.0;
}
void light() { DIFFUSE_LIGHT += toon_light(NORMAL,LIGHT,mix(1.0,ATTENUATION,0.76),LIGHT_COLOR); }
