shader_type spatial;

uniform float glow_strength = 0.14;

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.78;
	SPECULAR = 0.32;
	EMISSION = COLOR.rgb * glow_strength;
}
