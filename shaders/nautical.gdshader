shader_type spatial;
render_mode cull_disabled, diffuse_burley;

// U is a material swatch, painted together with the vertex colors in Blender.
varying vec3 pos;
varying flat float swatch;

void vertex() {
	pos = VERTEX;
	swatch = floor(UV.x * 5.0);
	if (OUTPUT_IS_SRGB) {
		COLOR.rgb = pow(COLOR.rgb, vec3(0.455));
	}
}

float cell_hash(vec2 p) {
	vec3 n = fract(vec3(p.xyx)*vec3(.1031,.117,.139));
	n += dot(n, n.yzx + 19.19);
	return fract((n.x+n.y)*n.z);
}

float mottling(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.), vec2(1.), fract(p));
	vec4 s = vec4(cell_hash(i), cell_hash(i+vec2(1.,0.)), cell_hash(i+vec2(0.,1.)), cell_hash(i+1.));
	return mix(mix(s.x,s.y,f.x),mix(s.z,s.w,f.x),f.y);
}

void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	vec3 pigment = COLOR.rgb;
	float detail = 1.0 - smoothstep(2.0, 11.0, -VERTEX.z);
	vec2 uv = vec2(pos.x + 0.61*pos.z, pos.y + 0.42*pos.z);
	float stain = mottling(uv*31.0);
	float fleck = mottling(uv*180.0);
	float shine = 0.0;
	float matte = 0.84;
	float tone = 1.0;
	if (swatch < 1.5 || swatch == 8.0) {
		// Timber along local Y, X or Z. Warp near knots.
		vec2 grain = swatch == 0.0 ? uv : vec2(pos.y+pos.z, pos.x);
		if (swatch == 8.) {
			grain = vec2(pos.x + pos.y, pos.z);
		}
		vec2 knot = (fract(grain*vec2(3.8,2.65)+vec2(0.72,0.28))-0.5) * vec2(2.2,1.58);
		float swirl = exp(-21.0*dot(knot,knot));
		grain.x += knot.x*0.094*swirl + 0.016*mottling(grain*7.);
		float wide = mottling(grain*vec2(66.,5.0));
		float fine = mottling(grain*vec2(279.,17.));
		tone = 0.73+0.36*wide+0.20*fine-0.30*swirl-0.28*smoothstep(0.72,0.85,0.45*wide+0.55*fine);
	} else if (swatch == 2.) {
		shine = 0.36;
		matte = 0.49 + 0.16*stain;
		tone = 0.82+0.26*stain+0.14*fleck;
	} else if (swatch == 3. || swatch == 5.) {
		vec2 fibre = swatch == 5.0 ? pos.xz + pos.y * 0.23 : uv;
		float weave = sin(fibre.x * 631.0) * sin(fibre.y * 717.0);
		weave *= 1.0 - smoothstep(0.001, 0.004, length(fwidth(fibre)));
		tone = 0.74 + 0.17 * fleck + 0.08 * weave + 0.19 * mottling(fibre * 8.0);
		matte = 0.98;
	} else if (swatch == 4.) {
		tone = 0.84+0.18*stain+0.18*fleck;
		matte = 0.8;
	} else if (swatch == 7.) {
		shine = 0.18;
		matte = 0.23;
	} else {
		matte = 0.58;
		tone = 0.91+0.18*fleck;
	}
	ALBEDO = pigment * mix(1.0,tone,detail);
	METALLIC = shine;
	ROUGHNESS = matte;
	SPECULAR = 0.24+0.2*shine;
}
