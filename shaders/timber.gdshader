shader_type spatial;
render_mode diffuse_burley;

// Planks use metric UVs. Round spars use local coordinates, even when tilted.
uniform vec3 tint = vec3(1.0);
uniform bool spar = false;
uniform float weathering : hint_range(0.0, 1.0) = 0.0;
varying vec3 timber_pos;
varying float end_grain;

void vertex() {
	timber_pos = VERTEX;
	end_grain = abs(NORMAL.y);
}

float cell_hash(vec2 p) {
	vec3 h = fract(vec3(p.xyx) * vec3(0.1031,0.11369,0.13787));
	h += dot(h, h.yzx + 19.19);
	return fract((h.x+h.y)*h.z);
}

float noise(vec2 uv) {
	vec2 p = floor(uv);
	vec2 f = fract(uv);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = vec4(cell_hash(p), cell_hash(p+vec2(1.,0.)), cell_hash(p+vec2(0.,1.)), cell_hash(p+1.));
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void fragment() {
	vec2 p = UV;
	if (spar) {
		p = vec2(0.16 * atan(timber_pos.x, timber_pos.z + 0.00001), timber_pos.y);
		// Compressed growth rings around knots and through the cut ends.
		vec2 knot = (fract(p * vec2(3.0, 1.27) + vec2(0.14, 0.68)) - 0.5) * vec2(1.6, 2.0);
		p.x += 0.11 * knot.x * exp(-26.0 * dot(knot, knot));
		if (end_grain > 0.9) {
			p = vec2(length(timber_pos.xz) * 2.2, timber_pos.z);
		}
	}
	float wash = noise(p * vec2(2.0, 0.64));
	p.x += 0.021 * sin(p.y * 2.3 + p.x * 2.0) + wash * 0.041;
	float grain = noise(p * vec2(53.0, 2.8));
	float vein = noise(p * vec2(158.0, 7.0));
	float lightness = 0.54 * wash + grain * 0.29 + vein * 0.17;
	vec3 wood = mix(vec3(0.23, 0.12, 0.09), vec3(0.75, 0.55, 0.34), lightness);
	ALBEDO = wood * (1.0 - 0.20 * smoothstep(0.78, 0.92, grain));
	if (!spar) {
		float knot = length((fract(UV*vec2(1.9,0.50)+vec2(.24,.69+sin(floor(UV.x*1.9+.24)*7.3)))-.5)*vec2(1.,1.53));
		float scar = (1.-smoothstep(.055,.16,knot))*(.20+.106*sin(knot*117.));
		float wet = smoothstep(.68,.92,wash) * 0.10;
		ALBEDO *= 1.0 - scar - wet;
		ALBEDO = mix(ALBEDO, vec3(.68,.57,.45),.16*grain);
	}
	if (spar) {
		float split = smoothstep(0.69, 0.92, vein * 0.62 + grain * 0.38);
		wood *= 0.77 + 0.29 * grain - 0.34 * split;
		wood = mix(wood, vec3(0.80, 0.64, 0.45), weathering * (wash * 0.65 + split * 0.25));
		ALBEDO = wood;
	}
	ALBEDO *= tint;
	ROUGHNESS = 0.89;
	SPECULAR = 0.21;
}
