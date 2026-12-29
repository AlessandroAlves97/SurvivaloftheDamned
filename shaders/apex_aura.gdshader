shader_type spatial;
render_mode blend_add, cull_front, unshaded, shadows_disabled, depth_draw_never;
#include "shark_motion.gdshaderinc"

void vertex() {
	swim(VERTEX, NORMAL);
	// Fine details (teeth and eyes) stay inside the main silhouette.
	float hull = hammer ? 1.0 - step(0.18, UV.x) : 1.0;
	VERTEX += NORMAL * hull * (0.056 + 0.009 * sin(TIME * 2.2));
}

void fragment() {
	float glow = smoothstep(0.0, 0.58, abs(dot(NORMAL, VIEW)));
	ALBEDO = vec3(1.0, 0.055, 0.015);
	ALPHA = glow * (0.145 + 0.043 * sin(TIME * 2.2));
}
