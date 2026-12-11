shader_type spatial;

uniform int surface_kind = 0;
uniform vec3 dark_color : source_color;
uniform vec3 light_color : source_color;

varying vec3 local_position;

float hash(vec2 point) {
	return fract(sin(dot(point, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 f = fract(point);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	local_position = VERTEX;
}

void fragment() {
	float pattern;
	if (surface_kind == 0) {
		float warp = noise(vec2(UV.x * 7.0, UV.y * 4.8));
		float grain = sin((UV.x + warp * 0.043) * 175.0) * 0.16;
		pattern = noise(vec2(UV.x * 28.0, UV.y * 4.0)) * 0.72 + 0.18 + grain;
	} else if (surface_kind == 1) {
		vec2 face = (local_position.xy + vec2(local_position.z, -local_position.z) * 0.52) * 53.0;
		float grain = noise(face * 3.1);
		float layers = sin(face.x * 0.28 + face.y * 1.4 + noise(face * 0.22) * 2.4);
		pattern = noise(face * 0.33) * 0.51 + grain * 0.26 + smoothstep(0.1, 1.0, layers) * 0.22;
	} else {
		float strand = sin(UV.x * 390.0 + UV.y * 75.0) * 0.19;
		pattern = noise(UV * vec2(18.0, 16.0)) * 0.53 + 0.28 + strand;
	}
	ALBEDO = mix(dark_color, light_color, clamp(pattern, 0.0, 1.0));
	ROUGHNESS = 0.87 + 0.1 * (1.0 - pattern);
	SPECULAR = 0.24;
}
