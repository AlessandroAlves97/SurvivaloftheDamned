shader_type spatial;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

float grain(vec3 p) {
	vec3 i = floor(p);
	vec3 f = smoothstep(vec3(0.), vec3(1.), fract(p));
	float h = dot(i, vec3(1., 57., 131.));
	vec4 offsets = h + vec4(0., 1., 57., 58.);
	vec4 a = fract(sin(offsets) * 43758.54);
	vec4 b = fract(sin(offsets + 131.) * 43758.54);
	vec4 s = mix(a,b,f.z);
	return mix(mix(s.x,s.y,f.x),mix(s.z,s.w,f.x),f.y);
}

void fragment() {
	vec3 color = OUTPUT_IS_SRGB ? pow(COLOR.rgb, vec3(0.455)) : COLOR.rgb;
	float grit = grain(local*165.);
	float stain = grain(local*23.);
	float edge = length(local.xz);
	float soot = (1.-smoothstep(0.12,0.3,edge)) * 0.62;
	soot += (1.-smoothstep(0.17,0.42,length(local-vec3(0.,0.50,0.40)))) * 0.47;
	ALBEDO = color * (0.62 + 0.56*grit + 0.25*stain) * (1.-soot);
	ROUGHNESS = 0.93;
}
