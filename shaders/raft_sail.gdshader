shader_type spatial;
render_mode cull_disabled, diffuse_burley;

void vertex() {
	float belly = sin(PI * UV.x) * sin(PI * UV.y);
	float wave = sin(TIME * 3.8 + UV.x * 7.5 + UV.y * 3.0);
	VERTEX.z -= belly * (0.22 + 0.055 * wave);
	NORMAL = normalize(vec3(0.24 * cos(PI * UV.x) * sin(PI * UV.y),
		-0.34 * sin(PI * UV.x) * cos(PI * UV.y), 1.0));
}

void fragment() {
	float edge = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y));
	float hem = smoothstep(0.018, 0.032, edge);
	float seam = smoothstep(0.006, 0.014, abs(UV.x - 0.52));
	vec3 canvas = mix(vec3(0.46, 0.32, 0.20), vec3(0.83, 0.71, 0.51), hem);
	float panel = 0.93 + 0.07 * step(0.52, UV.x);
	ALBEDO = canvas * panel * mix(0.69, 1.0, seam);
	float stripe = abs(UV.y - 0.81);
	float trim = 1.0 - smoothstep(0.033, 0.037, stripe);
	trim += 1.0 - smoothstep(0.005, 0.009, abs(stripe - 0.056));
	vec2 mark = abs(UV - vec2(0.5, 0.43)) * vec2(1.54, 1.0);
	float compass = min(mark.x, mark.y) + 0.25 * max(mark.x, mark.y);
	float star = (1.0 - smoothstep(0.068, 0.073, compass)) * smoothstep(0.014, 0.019, compass);
	float ring = 1.0 - smoothstep(0.009, 0.014, abs(length(mark) - 0.162));
	ALBEDO = mix(ALBEDO, vec3(0.13, 0.30, 0.32), max(star, max(ring, trim)) * hem);
	BACKLIGHT = ALBEDO * 0.38;
	ROUGHNESS = 0.96;
}
