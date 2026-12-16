shader_type spatial;
render_mode unshaded, depth_prepass_alpha, shadows_disabled;
uniform bool allowed = false;
uniform bool deck = false;

void vertex() {
	// Keep the projection clear of uneven boards on occupied tiles.
	if (deck && !allowed) {
		VERTEX.y += 0.035;
	}
}

void fragment() {
	vec3 tint = allowed ? vec3(0.21, 1.0, 0.39) : vec3(1.0, 0.055, 0.04);
	float top = dot(NORMAL, mat3(VIEW_MATRIX) * vec3(0.0, 1.0, 0.0));
	float grazing = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = tint * (0.74 + 0.26 * top);
	ALPHA = 0.59 + 0.14 * grazing * grazing;
}
