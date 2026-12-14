shader_type spatial;

uniform vec3 stone : source_color = vec3(0.34, 0.42, 0.43);
varying vec3 point;
varying float up;

void vertex() {
	point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = (MODEL_NORMAL_MATRIX * NORMAL).y;
}

void fragment() {
	float ledge = point.y + sin(point.x * 1.7 + point.z) * 0.14 + point.z * 0.18;
	float layer = sin(ledge * 5.0) + 0.48 * sin(ledge * 17.0 + point.x);
	float moss = smoothstep(0.32, 0.88, up + 0.25 * layer);
	vec3 surface = mix(stone, vec3(0.23, 0.41, 0.32), moss);
	float a = sin(point.x * 2.8 + point.z + TIME * 0.68);
	float b = cos(ledge * 2.2 - point.z * 1.8 + TIME * 0.42);
	float glint = (1.0 - smoothstep(0.0, 0.33, abs(a + b))) * smoothstep(-0.6, 0.7, up);
	ALBEDO = surface * (0.96 + layer * 0.14) + vec3(0.04, 0.13, 0.15) * glint;
	ROUGHNESS = 0.96;
}
