#include "toon.gdshaderinc"
// Vertex alpha: 0 light, 0.3 gold, 0.5 hair, 0.7 skin, 0.74 face, 0.86 embroidery, 0.89 ink, 0.92 eye, 1 cloth.
// UV.x: how far a place sways, in metres of a person. UV.y: where in the wave it is.
uniform float sway = 1.0;
uniform vec3 drag = vec3(0.0);      // where the air pushes everything loose, in her own space
vec3 swayed(vec3 p, vec2 uv, float material) {
	if (material > 0.905 && material < 0.94) return p; // Eye UVs belong to the iris.
	float k = uv.x * sway, a = uv.y;
	vec3 w = vec3(sin(gt * 1.5 + a * 1.7 + p.y * 3.4), 0.35 * sin(gt * 2.3 + a * 2.9 + p.y * 2.0), cos(gt * 1.2 + a * 2.3 + p.y * 2.8));
	return p + w * k * 0.55 + drag * k * 2.2;
}
