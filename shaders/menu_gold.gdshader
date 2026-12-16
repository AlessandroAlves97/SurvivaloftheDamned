shader_type canvas_item;
render_mode unshaded;

varying vec2 local;
uniform float gleam = -1.0;

float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
	local = VERTEX;
}

void fragment() {
	// Fine salt pitting and uneven tarnish in the lettering.
	vec2 p = floor(local * 1.35);
	float fine = hash(p);
	float flecks = hash(floor(p / 2.5));
	float wear = 0.8 + 0.21 * fine + 0.1 * flecks;
	if (fine * flecks < 0.013) {
		wear *= 0.45;
	}
	float patina = smoothstep(-0.9, 0.9, cos(local.y * 0.071 + 4.1));
	vec3 metal = mix(vec3(0.68, 0.49, 0.27), vec3(1.0, 0.93, 0.73), patina);
	float shine = max(0.0, 1.0 - abs((local.x + local.y * 0.42) / 500.0 - gleam) * 4.0);
	COLOR.rgb *= metal * wear + vec3(0.34, 0.28, 0.19) * shine * shine;
}
