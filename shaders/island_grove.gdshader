shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;

varying vec3 pos;

void vertex() {
	pos = VERTEX;
	vec3 root = MODEL_MATRIX[3].xyz;
	// The U swatches are bark, crown, stone and the forage rosette.
	float leaf = step(0.18, UV.x) * (1.0 - step(0.38, UV.x));
	float blade = step(0.58, UV.x);
	float phase = dot(root.xz, vec2(0.31, 0.19));
	float weight = leaf * clamp(length(VERTEX.xz) * 0.048, 0.0, 0.14) + blade * max(0.0, VERTEX.y) * 0.065;
	float pulse = TIME * 1.57 + phase + VERTEX.y * 0.38;
	VERTEX.xz += vec2(sin(pulse), cos(pulse * 0.84)) * weight;
	if (OUTPUT_IS_SRGB) {
		COLOR.rgb = pow(COLOR.rgb, vec3(0.46));
	}
	float warmth = sin(phase + root.x * 0.62);
	COLOR.rgb *= vec3(1.0 + 0.13 * warmth, 1.0 + 0.055 * warmth, 1.0 - 0.13 * warmth);
}

void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	float bark = 1.0 - step(0.18, UV.x);
	float rock = step(0.38, UV.x) * (1.0 - step(0.58, UV.x));
	vec3 base = COLOR.rgb;
	if (bark + rock > 0.0) {
		float texture_fade = 1.0 - smoothstep(5.0, 14.0, -VERTEX.z);
		float grain = dot(pos.xz, vec2(91.0, 111.0)) + pos.y * 3.2;
		float warp = sin(pos.y * 4.1 + pos.x * 25.0) + cos(pos.z * 19.0 - pos.y * 2.7);
		float grooves = sin(grain + 2.1 * warp) * sin(grain * 0.47 + warp);
		float strata = sin(pos.y * 46.0 + pos.x * 14.0 + 3.7 * warp) * sin(0.7 * grain);
		base *= 1.0 + texture_fade * (bark * 0.135 * grooves + rock * 0.056 * strata);
	} else {
		base *= 0.88 + 0.10 * smoothstep(1.5, 4.8, pos.y);
	}
	ALBEDO = base;
	ROUGHNESS = 0.87;
	SPECULAR = 0.14;
}
