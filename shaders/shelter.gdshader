shader_type spatial;
render_mode cull_disabled, diffuse_burley;

varying flat float kind;

void vertex(){
	kind = round(UV2.x);
	if (OUTPUT_IS_SRGB) {
		COLOR.rgb = pow(COLOR.rgb, vec3(0.455));
	}
}

float hash(vec2 p){
	vec3 v = fract(p.xyx * vec3(0.1031, 0.11369, 0.13787));
	v += dot(v, v.yzx + 19.19);
	return fract((v.x+v.y)*v.z);
}

float grain(vec2 p){
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.), vec2(1.), fract(p));
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),
		mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.)),f.x),f.y);
}

void fragment(){
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	vec2 uv = UV;
	float macro = grain(uv*3.);
	float mask = 1.-smoothstep(5.,23.,-VERTEX.z);
	float value = 1.;
	float metal = 0.;
	float rough = .89;
	if (kind < 0.5) {
		uv.x += 0.016*grain(uv*vec2(9.,2.)) + 0.003*sin(uv.y*22.);
		value = .65+.48*grain(uv*vec2(73.,3.))+.23*grain(uv*vec2(260.,13.));
	} else if (kind < 1.5) {
		float reed = uv.x*52. + 1.1*grain(uv*vec2(6.,2.));
		float strand = grain(vec2(floor(reed)*3., uv.y*2.));
		value = .5+.55*strand+.25*smoothstep(.0,.32,fract(reed))+.17*macro;
	} else if (kind < 2.5) {
		value = .67+.42*grain(uv*18.)+.25*grain(uv*175.);
	} else {
		metal = .52;
		rough = .46+.23*macro;
		value = .76+.25*grain(uv*74.)+.23*macro;
	}
	ALBEDO = COLOR.rgb * mix(.94,value,mask) * (.85+.21*macro);
	ROUGHNESS = rough;
	METALLIC = metal;
}
