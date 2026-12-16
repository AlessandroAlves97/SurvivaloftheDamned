shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform sampler2D painting : source_color, filter_linear, repeat_disable;

void fragment() {
	vec2 uv = UV;
	uv.x = min(uv.x, 1.994 - uv.x);
	vec3 skin = texture(painting, uv).rgb;
	float rim = pow(1.0 - abs(NORMAL.z), 2.0);
	float surface_light = max(dot(NORMAL, normalize(vec3(-0.25, 0.94, 0.24))), 0.0);
	ALBEDO = skin * (0.93 + 0.14 * surface_light + 0.24 * rim * surface_light);
}
