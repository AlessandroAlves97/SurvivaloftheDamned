shader_type spatial;
render_mode unshaded, depth_prepass_alpha, shadows_disabled;
uniform bool allowed = false;

void fragment() {
	vec3 tint = allowed ? vec3(.14,.89,.64) : vec3(.99,.21,.12);
	float rim = pow(1.0 - clamp(dot(NORMAL,VIEW),0.,1.),2.);
	float top = dot(NORMAL, mat3(VIEW_MATRIX) * vec3(0.,1.,0.));
	ALBEDO = mix(tint * (.73 + .24 * top),vec3(1.),.48 * rim);
	ALPHA = .48 + .37 * rim;
}
