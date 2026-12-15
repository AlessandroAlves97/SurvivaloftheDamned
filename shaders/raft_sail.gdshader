shader_type spatial;
render_mode cull_disabled, shadows_disabled, diffuse_burley;

#include "res://shaders/canvas.gdshaderinc"

uniform bool rolled = false;

void vertex() {
	if (!rolled) {
		float belly = sin(PI * UV.x) * sin(PI * UV.y);
		VERTEX.y -= 0.032 * sin(PI * UV.x) * UV.y + 0.009 * sin(35.0 * UV.x) * UV.y;
		float wave = sin(TIME * 3.8 + UV.x * 7.5 + UV.y * 3.0);
		VERTEX.z -= belly * (0.22 + 0.055 * wave);
		NORMAL = normalize(vec3(0.24 * cos(PI * UV.x) * sin(PI * UV.y),
			-0.34 * sin(PI * UV.x) * cos(PI * UV.y), 1.0));
	}
}

void fragment() {
	float fold = .916+.084*cos(UV.x*37.7+.6*sin(TIME+UV.y*7.));
	ALBEDO = canvas(rolled ? UV.yx : UV, 0.37) * fold * 0.87;
	BACKLIGHT = ALBEDO * 0.23;
	ROUGHNESS = 0.96;
}
