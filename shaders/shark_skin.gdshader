shader_type spatial;
render_mode cull_disabled;

// A wave travels along the spine, then the tail follows with a phase lag.
uniform vec2 sweep;
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic;
uniform float jaw;
uniform float fin_lift;

void vertex() {
	// The neutral mesh already shows its teeth. Close the lower jaw at rest.
	float chin = smoothstep(1.29, 1.79, -VERTEX.z) * (1.0 - smoothstep(-0.38, -0.12, VERTEX.y));
	VERTEX.y += chin * (0.155 - jaw * 0.22);
	VERTEX.y += fin_lift * smoothstep(0.64, 1.39, abs(VERTEX.x));
	float u = max(VERTEX.z - 0.35, 0.0);
	float fin = max(VERTEX.z - 1.81, 0.0);
	float slope = sweep.x * 2.0 * min(u, 1.46) + sweep.y * smoothstep(0.0, 0.19, fin);
	VERTEX.x += sweep.x * u * min(u, 1.46) + sweep.y * fin;
	VERTEX.z -= VERTEX.x * slope * 0.45;
	NORMAL = normalize(vec3(NORMAL.x + slope * NORMAL.z, NORMAL.y, NORMAL.z - slope * NORMAL.x));
}

void fragment() {
	ALBEDO = texture(skin, UV).rgb;
	ROUGHNESS = 0.53;
	SPECULAR = 0.34;
}
