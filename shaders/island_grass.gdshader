shader_type spatial;
render_mode cull_disabled;

uniform bool palm = false;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float tip = palm ? 0.08 * dot(VERTEX.xz - vec2(0.55, 0.18), VERTEX.xz - vec2(0.55, 0.18)) : VERTEX.y * VERTEX.y;
	VERTEX.x += sin(TIME * 1.7 + root.x * 0.32 + root.z * 0.24) * tip * 0.50;
	VERTEX.z += cos(TIME * 1.35 + root.z * 0.26) * tip * 0.30;
}

void fragment() {
	ALBEDO = COLOR.rgb * (palm ? 1.0 : 0.89);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ROUGHNESS = 0.92;
	SPECULAR = 0.18;
}
