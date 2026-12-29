shader_type spatial;
uniform float roast : hint_range(0.0, 1.0);
varying vec2 cut;
varying float face;
void vertex() {
	cut = VERTEX.xz;
	face = abs(NORMAL.y);
	if (OUTPUT_IS_SRGB) {
		COLOR.rgb = pow(COLOR.rgb, vec3(0.465));
	}
}

void fragment() {
	float band = cut.y + cut.x * 0.48 + 0.003 * sin(65.0 * cut.x);
	float stripe = 1.0 - smoothstep(0.02, 0.16, abs(fract(19.0 * band) - 0.5));
	float tone = dot(COLOR.rgb, vec3(0.25, 0.55, 0.2));
	vec3 baked = mix(vec3(0.16, 0.044, 0.01), vec3(1.0, 0.74, 0.36), tone);
	baked *= 1.0 - 0.65 * stripe * smoothstep(0.1, 0.9, roast) * face;
	ALBEDO = mix(COLOR.rgb, baked, roast);
	ROUGHNESS = 0.45 + 0.32 * roast;
}
