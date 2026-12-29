shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;

uniform bool jelly = false;
varying vec3 rest;
varying float pulse;

void vertex() {
	rest = VERTEX;
	if (OUTPUT_IS_SRGB) {
		COLOR.rgb = pow(COLOR.rgb, vec3(0.465));
	}
	float phase = TIME * 2.24 + MODEL_MATRIX[3].y * 0.65;
	pulse = sin(phase);
	if (jelly) {
		float trail = max(0.0, -rest.y);
		float squeeze = sin(phase - rest.y * 3.0);
		float skirt = 1.0 - smoothstep(0.0, 0.34, rest.y);
		VERTEX.xz *= 1.0 - 0.145 * squeeze * skirt;
		VERTEX.y += 0.047 * squeeze * (1.0 - skirt) + 0.035 * pulse;
		VERTEX.x += trail * 0.105 * sin(phase + rest.y * 4.0 + rest.z * 3.0);
		VERTEX.z += trail * 0.068 * sin(phase * 0.75 + rest.y * 4.7 + rest.x * 3.0);
	} else {
		float span = abs(rest.x);
		float wave = phase - span * 1.72 - rest.z * 1.54;
		float tail = max(0.0, rest.z - 0.43);
		VERTEX.y += span * span * (0.305 * sin(wave) + 0.058);
		VERTEX.x *= 1.0 - span * 0.064 * sin(wave) * sin(wave);
		VERTEX.x += tail * 0.14 * sin(phase - rest.z * 2.9);
		NORMAL.x -= sign(rest.x) * span * (0.61 * sin(wave) - 0.52 * span * cos(wave)) * NORMAL.y;
		NORMAL = normalize(NORMAL);
	}
}

void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.42;
	ALPHA = 1.0;
	if (jelly) {
		float bell = 1.0 - step(0.18, UV.x);
		float radius = length(rest.xz);
		float a = atan(rest.z, rest.x);
		float spokes = pow(max(0.0, cos(16.0 * a + 0.44 * sin(radius * 14.0))), 14.0);
		float band = 1.0 - smoothstep(0.005, 0.064, abs(rest.y - 0.028));
		float light = bell * (spokes * 0.56 + band * 0.38 + rim * 0.67);
		ALBEDO *= 0.55;
		EMISSION = COLOR.rgb * (0.22 + 0.06 * pulse) + vec3(0.29, 0.57, 0.74) * light;
		ALPHA = mix(1.0, min(0.94, 0.42 + light + 0.17 * rim), bell);
		ROUGHNESS = 0.26;
	} else {
		if (UV.x < 0.18) {
			// Broken rows of pale spots across the eagle ray's dorsal surface.
			vec2 p = rest.xz * vec2(11.0, 12.0);
			p.y += sin(p.x * 0.47) * 0.76;
			p.x += sin(p.y * 1.2) * 0.36;
			p.x += mod(floor(p.y), 2.0) * 0.5;
			vec2 h = fract(sin(floor(p) * mat2(vec2(17.4, 51.7), vec2(9.2, 31.9))) * 413.2);
			float d = length(fract(p) - 0.5 + (h - 0.5) * 0.68);
			float spots = 1.0 - smoothstep(0.078, 0.15 + h.y * 0.14, d);
			float mask = smoothstep(-0.01, 0.06, rest.y) + smoothstep(0.4, 0.8, abs(rest.x));
			ALBEDO = mix(ALBEDO, vec3(0.76,0.9,0.82), spots * min(mask,1.0) * 0.84);
		}
		ALBEDO += vec3(0.09,0.15,0.18) * rim;
		ROUGHNESS = UV.x > 0.38 ? 0.19 : 0.53;
	}
}
