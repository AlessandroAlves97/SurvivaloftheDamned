uniform vec2 sweep;
uniform bool hammer;
uniform float jaw;
uniform float fin_lift;

void swim(inout vec3 point, inout vec3 norm) {
	// The neutral mesh already shows its teeth. Close the lower jaw at rest.
	float chin = smoothstep(1.29, 1.79, -point.z) * (1.0 - smoothstep(-0.38, -0.12, point.y));
	point.y += chin * (hammer ? -jaw * 0.11 : 0.155 - jaw * 0.22);
	point.y += fin_lift * smoothstep(-1.7, -1.0, point.z) * smoothstep(0.64, 1.39, abs(point.x));
	float u = max(point.z - 0.35, 0.0);
	float fin = max(point.z - 1.81, 0.0);
	float slope = sweep.x * 2.0 * min(u, 1.46) + sweep.y * smoothstep(0.0, 0.19, fin);
	point.x += sweep.x * u * min(u, 1.46) + sweep.y * fin;
	point.z -= point.x * slope * 0.45;
	norm = normalize(vec3(norm.x + slope * norm.z, norm.y, norm.z - slope * norm.x));
}
