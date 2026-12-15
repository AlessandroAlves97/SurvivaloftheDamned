shader_type spatial;
render_mode diffuse_burley;

// Painted complexion and occlusion. The UVs follow the deforming skin.
void vertex() {
	if (OUTPUT_IS_SRGB) {
		COLOR.rgb = pow(COLOR.rgb, vec3(0.455));
	}
}

float pigment(vec2 i) {
	vec3 p = fract(i.xyx * vec3(.1031, .11369, .13787));
	p += dot(p, p.yzx + 19.19);
	return fract((p.x + p.y) * p.z);
}

float variation(vec2 uv) {
	vec2 i = floor(uv);
	vec2 f = smoothstep(vec2(0.), vec2(1.), fract(uv));
	return mix(mix(pigment(i), pigment(i + vec2(1., 0.)), f.x),
			mix(pigment(i + vec2(0., 1.)), pigment(i + 1.), f.x), f.y);
}

void fragment() {
	vec2 mm = (UV - 0.5) * 500.0;
	float undertone = variation(mm * 0.105) - 0.5;
	float grain = variation(mm * 0.78);
	float sun_spots = smoothstep(0.86, 0.97, variation(mm * 0.41));
	float detail = 1.0 - smoothstep(0.6, 2.8, length(fwidth(mm)));
	float tone = 1.0 + 0.064 * undertone + detail * (0.043 * (grain - 0.5) - 0.078 * sun_spots);
	ALBEDO = COLOR.rgb * tone;
	ROUGHNESS = 0.73 + 0.09 * undertone;
	SPECULAR = 0.18;
}
