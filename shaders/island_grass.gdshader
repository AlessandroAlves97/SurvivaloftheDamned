shader_type spatial;
render_mode cull_disabled;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float tip = VERTEX.y * VERTEX.y;
	VERTEX.x += sin(TIME * 1.7 + root.x * 0.32 + root.z * 0.24) * tip * 0.50;
	VERTEX.z += cos(TIME * 1.35 + root.z * 0.26) * tip * 0.30;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.92;
	SPECULAR = 0.18;
}
