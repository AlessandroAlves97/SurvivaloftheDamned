shader_type spatial;
// A thin sail scatters sunlight. Keep its shadow on deck without self-shadow bands.
render_mode cull_disabled, shadows_disabled, diffuse_lambert_wrap;

// UV.x counts the sewn panels. UV.y runs from yard to foot.
varying vec3 rest;

void vertex() {
	rest = VERTEX;
	if (OUTPUT_IS_SRGB) {
		COLOR.rgb = pow(COLOR.rgb, vec3(.455));
	}
	float gust = TIME * 1.57 + rest.z * .61 + rest.y * .74;
	float ripple = sin(4.1 * rest.x + gust * 2.2 - UV.y * 7.0);
	float billow = sin(UV.y * 3.14159);
	// Pin the lower corners to their sheets. Panel counts are integral.
	float hem = UV.y * UV.y * (1.0 - cos(UV.x * 6.283)) * .5;
	VERTEX.z -= (.075 * sin(gust) + .022 * ripple) * billow + .018 * ripple * hem;
	VERTEX.y += hem * (.014 * sin(gust + rest.x) + .006 * ripple);
}

float hash(vec2 p) {
	vec3 h = fract(p.xyx * vec3(.1031, .11369, .13787));
	h += dot(h, h.yzx + 19.19);
	return fract((h.x+h.y)*h.z);
}

float noise_2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(.0), vec2(1.), fract(p));
	return mix(mix(hash(i), hash(i+vec2(1,0)), f.x),
		mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x), f.y);
}

void fragment() {
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	vec2 dist = abs(fract(UV + .5) - .5);
	vec2 pixel = max(fwidth(UV),vec2(.0001));
	vec2 band = 1.0 - smoothstep(vec2(.012,.007),vec2(.012,.007)+pixel,dist);
	float seam = max(band.x,band.y) * (1.0 - smoothstep(.13,.52,pixel.x));
	vec2 patch = vec2(UV.x, rest.y + rest.z * .61);
	float dye = noise_2d(patch * 2.6);
	float wear = noise_2d(patch * vec2(7.,1.7));
	float fibres = noise_2d(patch * vec2(84.,8.));
	float fold = cos(UV.x * 6.283 + .52 * dye);
	float value = .65 + .34*dye + .23*wear + .17*fibres - .11*fold;
	ALBEDO = COLOR.rgb * vec3(.86,.93,1.0) * value * (1.0 - .32*seam);
	ROUGHNESS = .89;
	SPECULAR = .17;
}
