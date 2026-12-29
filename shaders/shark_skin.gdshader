shader_type spatial;
render_mode cull_disabled;

#include "shark_motion.gdshaderinc"
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic;
uniform bool apex;
uniform float wound;

void vertex() {
	if (hammer && OUTPUT_IS_SRGB) {
		COLOR.rgb = pow(COLOR.rgb, vec3(0.465));
	}
	swim(VERTEX, NORMAL);
}

void fragment() {
	ALBEDO = hammer ? COLOR.rgb : texture(skin, UV).rgb;
	float edge = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float pulse = apex ? (0.93 + 0.16 * sin(TIME * 2.2)) * edge * edge : 0.0;
	EMISSION = vec3(1.0, 0.045, 0.015) * (pulse + wound * 0.32);
	ROUGHNESS = 0.53;
	SPECULAR = 0.34;
}
