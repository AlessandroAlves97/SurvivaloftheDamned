shader_type spatial;
render_mode cull_disabled;

varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
	// The Blender exporter stores linear vertex paint in glTF.
	if (OUTPUT_IS_SRGB) {
		COLOR.rgb = pow(COLOR.rgb, vec3(0.48));
	}
}

void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	// Bands authored in Blender: skin and fins, enamel, eyes, throat, gums and bulb.
	float throat = step(0.60, UV.x) * (1.0 - step(0.78, UV.x));
	float skin = 1.0 - step(0.18, UV.x);
	float enamel = step(0.18, UV.x) * (1.0 - step(0.38, UV.x));
	float gums = step(0.78, UV.x);
	float eye = step(0.38, UV.x) * (1.0 - step(0.58, UV.x));
	vec3 p = local_pos * 114.0;
	p += 1.45 * sin(p.zxy * 0.75 + p.yzx * 0.37);
	float spots = sin(p.x + p.y) * sin(p.y + p.z) * sin(p.z + p.x * 0.64);
	ALBEDO = COLOR.rgb * (1.0 + skin * spots * 0.32) * (1.0 - 0.50 * throat);
	ALBEDO *= mix(vec3(1.0), vec3(1.17, 0.86, 0.76), skin);
	ROUGHNESS = mix(0.47 - skin * 0.21 * spots + 0.47 * throat - 0.13 * gums, 0.19, eye);
	SPECULAR = mix(0.21, 0.48, eye) * (1.0 - throat);
	EMISSION = COLOR.rgb * (0.1 * enamel + 0.045 * gums);
	if (UV.x > 0.93) {
		EMISSION = COLOR.rgb * vec3(0.96, 1.23, 1.58);
	}
}
