// Keep opaque depth and shadows. A single screen-space threshold belongs to
// exactly one silhouette during a handoff. Distance is measured per root, not
// to a MultiMesh cell. INSTANCE_CUSTOM.x is its maximum draw distance in m.
uniform float detail_scale = 1.0;
uniform float canopy_scale = 1.0;
uniform float marker_range = 0.0;
varying flat vec2 show_range;

vec2 prop_range(vec3 root, float limit, vec2 tier) {
	float radius = distance(cam_pos,root);
	float jitter = 0.90 + 0.10*hash21(floor(root.xz*3.0));
	limit = max(limit,marker_range);
	float end = limit*detail_scale*jitter;
	float coverage = limit>2.0 ? 1.0-smoothstep(0.69*end,end,radius) : 1.0;
	if (tier.y>1.0) {
		float swap = tier.y*jitter*canopy_scale;
		float fine = 1.0-smoothstep(0.57*swap,swap,radius);
		if (tier.x<1.5) return vec2(0.0,fine*coverage);
		return vec2(fine*coverage,coverage);
	}
	return vec2(0.0,coverage);
}

bool prop_hidden(vec2 pixel, vec2 interval) {
	if (interval == vec2(0.0,1.0)) return false;
	float rank = fract(52.982 * fract(dot(floor(pixel),vec2(0.06711,0.00584))));
	return rank < interval.x || rank >= interval.y;
}
