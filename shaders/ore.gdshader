shader_type spatial;
render_mode specular_schlick_ggx;

uniform vec3 oxide : source_color;
uniform vec3 metal : source_color;
uniform float richness = 1.0;
varying vec3 stone;

float hash(vec3 p) {
	p = fract(p * vec3(0.1031,0.11369,0.13787));
	p += dot(p, p.yzx + 19.19);
	return fract((p.x + p.y) * p.z);
}

float noise3(vec3 p) {
	vec3 q = floor(p);
	vec3 f = fract(p);
	f = f*f*(3.0-2.0*f);
	vec3 x=vec3(1,0,0), y=vec3(0,1,0), z=vec3(0,0,1);
	return mix(mix(mix(hash(q),hash(q+x),f.x),mix(hash(q+y),hash(q+y+x),f.x),f.y),
		mix(mix(hash(q+z),hash(q+z+x),f.x),mix(hash(q+z+y),hash(q+z+y+x),f.x),f.y),f.z);
}

void vertex() {
	stone = VERTEX;
}

void fragment() {
	// The cut crosses the whole rock, with flecks of bare metal on fresh facets.
	vec3 p = stone;
	p.y += 0.54 * p.x - 0.32 * p.z;
	float warp = noise3(p * 3.6);
	float grains = noise3(p * 28.0);
	float grit = noise3(p * 113.0);
	float detail = grains * 0.6 + grit * 0.4;
	float field = noise3(p * vec3(3.7, 6.6, 4.2) + warp * 1.72) + (detail - 0.5) * 0.36;
	float rust = smoothstep(0.50,0.61,field);
	float glint = smoothstep(0.26,0.44,1.0-field+0.18*(grit-0.5));
	float crack = smoothstep(0.0,0.031,abs(field - 0.39));
	vec3 host = mix(vec3(0.082,0.079,0.086), metal, smoothstep(0.18,0.72,detail) * 0.84);
	vec3 vein = mix(oxide * 0.40, oxide * 1.15, smoothstep(0.15,0.82,detail));
	ALBEDO = mix(host,vein,rust) * mix(0.50,1.0,smoothstep(-0.32,0.24,stone.y)) * (0.55 + 0.45 * crack) * (0.73 + 0.55 * warp);
	float bare = richness * glint * (1.0 - rust) * smoothstep(0.20,0.68,detail);
	// Only wall seams carry this UV channel. Exposed metal tapers into
	// stained, matte shale where both surfaces meet.
	if (UV.y > 0.5) {
		float contact = smoothstep(0.42, 0.92, UV.x + 0.39 * (warp - 0.5) + 0.58 * (detail - 0.5));
		vec3 shale = mix(vec3(0.067, 0.081, 0.091), vec3(0.22, 0.23, 0.21), warp);
		vec3 stain = mix(shale, oxide, rust * 0.23) * (0.50 + detail * 0.79);
		ALBEDO = mix(ALBEDO, stain, contact);
		bare *= 1.0 - contact;
	}
	METALLIC = 0.46 * bare;
	ROUGHNESS = mix(0.88,0.23,bare);
	SPECULAR = 0.37 + 0.48 * bare;
	// Perturb the specular surface without changing the collision silhouette.
	vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX);
	vec3 tx = cross(dy, NORMAL), ty = cross(NORMAL, dx);
	float det = dot(dx, tx);
	float h = (0.006 * detail + 0.004 * crack) * length(MODEL_MATRIX[0].xyz);
	NORMAL = normalize(NORMAL - (tx * dFdx(h) + ty * dFdy(h)) * sign(det) / max(abs(det), 0.000000001));
}
