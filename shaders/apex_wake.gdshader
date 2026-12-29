shader_type spatial;
render_mode blend_mix, fog_disabled, cull_disabled, unshaded, shadows_disabled, depth_draw_never;

uniform float strength = 1.0;

void fragment() {
	float age = UV.x;
	float span = 2.0 * UV.y - 1.0;
	float phase = 11.0 * age - TIME * 2.4;
	float shift = 0.20 * sin(phase) * age;
	float halo = 1.0 - smoothstep(0.57, 1.0, abs(span - shift));
	float fin = 0.60 + 0.09 * sin(phase);
	float strands = 1.0 - smoothstep(0.0, 0.35, abs(abs(span - shift) - fin));
	float falloff = 1.0 - smoothstep(0.0, 0.96, age);
	falloff *= 1.0 - smoothstep(40.0, 95.0, length(VERTEX));
	ALBEDO = vec3(1.0, 0.055, 0.015);
	float glow = strength * (0.145 + 0.043 * sin(TIME * 2.2)) * falloff * halo;
	// Soft veil with a second filament along the two tips of the fin.
	float veil = mix(1.0, 0.8, smoothstep(0.0, 0.22, age));
	ALPHA = 1.0 - (1.0 - glow * veil) * (1.0 - glow * strands);
}
