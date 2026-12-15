// Unbleached canvas. The same panels hang from the broken and repaired yard.
float flax_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	vec4 a = dot(i, vec2(1.0, 57.0)) + vec4(0.0, 1.0, 57.0, 58.0);
	vec4 h = fract(sin(a) * 14375.71);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

float seam_line(float x, float width) {
	float aa = max(fwidth(x) * 0.6, 0.0005);
	return 1.0 - smoothstep(width - aa, width + aa, abs(x));
}

vec3 canvas(vec2 uv, float wear) {
	vec2 warp = uv + 0.002 * sin(uv.yx * vec2(17.0, 29.0));
	float cut = warp.x * 6.0;
	float panel = floor(cut);
	float dust = flax_noise(uv * vec2(8.0, 6.0));
	float stain = flax_noise(uv * vec2(32.0, 18.0));
	float spot = smoothstep(0.5, 0.88, dust * 0.62 + stain * 0.38);
	float drip = flax_noise(uv * vec2(95.0, 6.0));
	float hem = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
	float waterline = smoothstep(0.74, 1.08, uv.y + 0.12 * dust + 0.05 * drip);
	float age = clamp(0.08 + 0.31 * wear + 0.32 * spot + 0.21 * waterline + 0.08 * drip, 0.0, 1.0);
	vec3 flax = mix(vec3(0.80, 0.72, 0.58), vec3(0.31, 0.218, 0.144), age);
	float seam = 0.5 - abs(fract(cut) - 0.5);
	float stitches = smoothstep(0.0, 0.2, sin(uv.y * 396.0));
	float thread = sin(uv.x * 940.0) * sin(uv.y * 655.0);
	float weave = 1.0 + 0.048 * thread * (1.0 - smoothstep(0.0007, 0.0026, fwidth(uv.x)));
	flax *= 0.96 + 0.042 * cos(panel * 2.3) + 0.05 * (stain - 0.5);
	flax *= 1.0 - 0.18 * seam_line(seam, 0.018) - 0.16 * seam_line(seam - 0.04, 0.006) * stitches;
	flax *= 1.0 - 0.12 * seam_line(hem, 0.013) - 0.14 * seam_line(hem - 0.014, 0.0018);
	return flax * weave;
}
