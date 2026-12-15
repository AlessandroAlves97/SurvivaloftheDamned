shader_type spatial;
render_mode cull_disabled;

uniform float roast : hint_range(0.0, 1.0) = 0.0;
varying vec2 flank;

void vertex() {
	flank = VERTEX.zy;
	if (OUTPUT_IS_SRGB) {
		COLOR.rgb = pow(COLOR.rgb, vec3(0.465));
	}
}

void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	// UV swatches distinguish the enamel of the scales, fins and cornea.
	float skin = 1.0 - step(0.18, UV.x);
	float eye = step(0.38, UV.x);
	float sheen = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec2 p = flank * vec2(66.0, 92.0);
	float fade = 1.0 - smoothstep(0.25, 0.75, max(fwidth(p.x), fwidth(p.y)));
	float scallop = cos(p.x * 6.28318 + 1.8 * cos(p.y * 3.14159));
	float glint = skin * fade * scallop * cos(p.y * 6.28318);
	ALBEDO = COLOR.rgb * (1.0 + glint * 0.064);
	ALBEDO += vec3(0.05, 0.125, 0.14) * sheen * sheen * skin;
	ROUGHNESS = mix(0.52 - 0.17 * skin - 0.10 * glint, 0.17, eye);
	SPECULAR = 0.26 + 0.24 * eye;
	if (roast > 0.0) {
		// Follow the flank, leaving the eye and the tips of the fins distinct.
		float band = flank.x + flank.y * 0.45 + 0.01 * sin(flank.y * 18.0);
		float score = abs(fract(band * 12.0 + 0.5) - 0.5);
		float stripe = (1.0 - smoothstep(0.045, 0.12, score))
			* (1.0 - smoothstep(0.08, 0.13, abs(band)))
			* (1.0 - smoothstep(0.046, 0.089, abs(flank.y))) * skin;
		float tone = dot(COLOR.rgb, vec3(0.23, 0.54, 0.23));
		vec3 golden = mix(vec3(0.38, 0.14, 0.045), vec3(1.0, 0.72, 0.33), tone);
		golden *= (0.76 + 0.24 * skin + glint * 0.14) * (1.0 - 0.78 * stripe);
		ALBEDO = mix(ALBEDO, golden, roast * (1.0 - eye));
		ROUGHNESS += 0.20 * roast;
	}
}
