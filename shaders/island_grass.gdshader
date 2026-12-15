shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float phase = dot(root.xz, vec2(0.31, 0.19));
	float tip = max(0.0, VERTEX.y);
	VERTEX.xz += vec2(sin(TIME * 1.57 + phase), cos(TIME * 1.2 + phase)) * tip * tip * 0.54;
	COLOR.rgb *= 0.84 + 0.12 * sin(phase * 4.8);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.95;
	SPECULAR = 0.05;
}
