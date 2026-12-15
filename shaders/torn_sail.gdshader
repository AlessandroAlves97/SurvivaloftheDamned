shader_type spatial;
render_mode cull_disabled, shadows_disabled, diffuse_burley;

#include "res://shaders/canvas.gdshaderinc"

void vertex() {
	float loose = smoothstep(0.0, 0.9, UV.y);
	VERTEX.z += loose * (0.075 * sin(UV.x * 16.0 + UV.y * 5.0 + TIME * 4.0)
		+ 0.045 * sin(UV.x * 35.0 - TIME * 6.0));
}

void fragment() {
	float threads = abs(fract(UV.x * 43.0 + 0.16) - 0.5);
	float hem = 0.97 - UV.x * 0.34 - 0.10 * sin(UV.x * 11.0) - 0.14 * threads;
	float rip = min(abs(UV.x - 0.32 - UV.y * 0.05), abs(UV.x - 0.77 + UV.y * 0.08));
	float ragged_width = (UV.y - 0.27) * (0.075 + 0.03 * threads);
	if (UV.y > hem || rip < ragged_width || UV.x < UV.y * 0.055) {
		discard;
	}
	float fold = 0.82 + 0.18 * sin(UV.x * 22.0 + UV.y * 3.0);
	float grime = smoothstep(0.44, 0.96, UV.y + 0.075 * sin(UV.x * 31.0));
	ALBEDO = canvas(UV,0.36+grime*0.72) * fold * (1.0-.19*grime);
	BACKLIGHT = ALBEDO * 0.42;
	ROUGHNESS = 0.98;
}
