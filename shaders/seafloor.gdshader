shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 sand_light_color : source_color = vec3(0.75, 0.67, 0.46);
uniform vec3 sand_dark_color : source_color = vec3(0.42, 0.41, 0.30);
uniform vec3 rock_color : source_color = vec3(0.31, 0.35, 0.38);
uniform vec3 deep_rock_color : source_color = vec3(0.12, 0.14, 0.25);
uniform vec3 reef_moss_color : source_color = vec3(0.18, 0.38, 0.28);
uniform vec3 caustic_color : source_color = vec3(0.35, 0.78, 0.92);
uniform float caustic_strength : hint_range(0.0, 1.0) = 0.34;
uniform float daylight : hint_range(0.0, 1.0) = 1.0;
uniform vec2 caldera_center;

varying vec3 v_world_pos;
varying vec3 v_world_normal;
varying float v_turf;
varying float v_cavern;
varying float v_shade;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 4; i++) {
		v += amp * value_noise(p);
		p = p * 2.03 + vec2(17.1, 31.7);
		amp *= 0.5;
	}
	return v;
}

float caustic_pattern(vec2 uv, float t) {
	vec2 p1 = uv * 0.38 + vec2(t * 0.18, -t * 0.14);
	vec2 p2 = uv * 0.42 + vec2(-t * 0.15, t * 0.21);
	float w1 = abs(sin(p1.x * 3.1 + cos(p1.y * 2.7 + t)) + cos(p1.y * 3.4 - sin(p1.x * 2.9 - t)));
	float w2 = abs(sin(p2.x * 2.8 - cos(p2.y * 3.2 - t)) + cos(p2.y * 2.6 + sin(p2.x * 3.5 + t)));
	float c = pow(clamp(1.0 - min(w1, w2) * 0.48, 0.0, 1.0), 3.5);
	return c;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_NORMAL_MATRIX * NORMAL));
	v_turf = COLOR.r;
	v_cavern = COLOR.g;
	v_shade = COLOR.b;
}

void fragment() {
	vec2 xz = v_world_pos.xz;
	float n_macro = fbm(xz * 0.045);
	float n_detail = fbm(xz * 0.35);

	float depth = max(0.0, -v_world_pos.y);
	float sand_ripples = sin(xz.x * 2.4 + sin(xz.y * 1.6) * 1.5 + n_detail * 2.0) * 0.5 + 0.5;
	vec3 sand_col = mix(sand_dark_color, sand_light_color, clamp(n_macro * 0.75 + sand_ripples * 0.25, 0.0, 1.0));
	float shelf = 1.0 - smoothstep(12.0, 33.0, depth);
	float deep = smoothstep(28.0, 128.0, depth);
	float moss = smoothstep(0.33, 0.69, n_macro) * shelf;
	sand_col = mix(sand_col, reef_moss_color, moss * 0.70);
	sand_col = mix(sand_col, vec3(0.23, 0.27, 0.34), deep * 0.85);

	float normal_y = normalize(v_world_normal).y;
	float slope = 1.0 - clamp(normal_y, 0.0, 1.0);
	float rock_mask = smoothstep(0.11, 0.42, slope + (n_detail - 0.5) * 0.20);
	float layers = sin(depth * 1.08 + n_macro * 5.0 + n_detail * 0.6) * 0.5 + 0.5;
	vec3 layered_rock = mix(rock_color * 0.69, rock_color * 1.22, layers);
	layered_rock = mix(layered_rock, deep_rock_color * mix(0.75, 1.30, layers), deep);
	vec3 base_col = mix(sand_col, layered_rock, clamp(rock_mask + deep * 0.54, 0.0, 1.0));
	float volcanic = 1.0 - smoothstep(26.0, 60.0, distance(xz, caldera_center) + n_macro * 9.0);
	vec3 mineral_sediment = mix(vec3(0.17, 0.14, 0.14), vec3(0.42, 0.27, 0.16),
		mix(n_detail, layers, rock_mask));
	base_col = mix(base_col, mineral_sediment, volcanic * 0.78);

	float depth_attenuation = 1.0 - smoothstep(3.0, 43.0, depth);
	float up_facing = smoothstep(0.1, 0.75, normal_y);
	float caustics = caustic_pattern(xz, TIME * 0.85) * depth_attenuation * up_facing * caustic_strength * daylight;
	float dry_shore = smoothstep(-0.91, 0.15, v_world_pos.y);
	float wetness = 1.0 - smoothstep(0.02, 0.38, v_world_pos.y + n_detail * 0.08);
	float dry_rock = smoothstep(0.17, 0.45, slope + (n_detail - 0.5) * 0.15) * smoothstep(0.5, 3.3, v_world_pos.y);
	float grain = value_noise(xz * 3.9);
	float flecks = (value_noise(xz * 21.0) - 0.5) * (1.0 - smoothstep(14.0, 36.0, -VERTEX.z));
	float patches = smoothstep(0.24, 0.72, n_detail + grain * 0.26 - 0.14);
	float ripples = sin(xz.y * 13.0 + xz.x * 4.6 + n_detail * 11.0);
	vec3 beach_sand = mix(vec3(0.48, 0.365, 0.227), vec3(0.70, 0.586, 0.409),
		n_macro * 0.35 + patches * 0.32 + grain * 0.26 + sand_ripples * 0.07);
	beach_sand *= 1.0 + flecks * 0.105 + ripples * 0.022;
	beach_sand *= mix(vec3(1.0), vec3(0.60, 0.68, 0.75), wetness);
	float grass_border = smoothstep(0.23, 0.73, v_turf + (grain - 0.5) * 0.29 + (patches - 0.5) * 0.34);
	vec3 grass = mix(vec3(0.09, 0.194, 0.081), vec3(0.315, 0.42, 0.119),
		n_macro * 0.27 + patches * 0.49 + grain * 0.24);
	grass *= 1.0 + 0.16 * flecks;
	vec3 dry_ground = mix(beach_sand, grass, grass_border);
	dry_ground = mix(dry_ground, vec3(0.33, 0.32, 0.29) * (0.85 + n_detail * 0.35), dry_rock * 0.65);

	if (v_cavern > 0.01) {
		vec2 face = vec2(dot(xz, vec2(0.87, 0.51)), depth + 0.16 * xz.x - 0.06 * xz.y);
		face.y -= max(v_world_pos.y, 0.0);
		float warp = fbm(face * 0.8);
		float cracks = abs(sin(face.y * 3.8 + warp * 4.2 + n_detail));
		float weather = value_noise(face * 13.0 + xz * 4.2);
		float sediment = fbm(xz * 1.2);
		vec3 shale = mix(vec3(0.11, 0.135, 0.16), vec3(0.39, 0.385, 0.31), warp);
		shale *= (0.70 + 0.36 * weather) * mix(0.56, 1.04, smoothstep(0.02, 0.19, cracks));
		shale *= 0.64 + 0.36 * up_facing;
		float rubble = value_noise(xz * 7.65 + face.y * 0.66);
		shale *= 0.71 + 0.53 * rubble;
		base_col = mix(base_col, shale, smoothstep(0.09, 0.91, v_cavern + (warp - 0.5) * 0.38));
		base_col *= (1.0 - v_shade) * (1.0 + (weather + sediment - 1.0) * v_shade);
		base_col = mix(base_col, vec3(0.067,0.076,0.069) * (sediment + rubble * 0.82), v_shade);
		dry_ground = mix(dry_ground, shale * (1.0 - v_shade * 0.5), smoothstep(0.0, 0.74, v_cavern));
		caustics *= mix(1.0, 0.09, smoothstep(0.0, 0.65, v_cavern));
	}
	ALBEDO = mix(base_col + caustic_color * caustics * mix(0.38, 0.88, smoothstep(0.0, 5.0, depth)), dry_ground, dry_shore);
	ROUGHNESS = mix(0.92, 0.78, rock_mask) - 0.46 * wetness * dry_shore;
	SPECULAR = 0.25;
}
