shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec3 shallow_color : source_color;
uniform vec3 deep_color : source_color;
uniform vec3 foam_color : source_color;
uniform float roughness : hint_range(0.0, 1.0) = 0.21;
uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D swell : repeat_enable, filter_linear_mipmap;
uniform vec4 waves[3];
uniform vec2 hold_half = vec2(0.0);
uniform vec4 ship_frame;
uniform float grid_step = 0.5;
uniform float wave_time = 0.0;
varying vec2 sea_pos;

void vertex() {
	// Keep a half-metre grid around the swimmer and stretch only the horizon.
	vec2 cell = VERTEX.xz * (90.0 / 600.0);
	vec2 outer = max((abs(cell) - 60.0) / 30.0, vec2(0.0));
	VERTEX.xz = cell * grid_step + sign(cell) * outer * outer * outer * (600.0 - 90.0 * grid_step);
	sea_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	vec2 slope = vec2(0.0);
	float h = 0.0;
	for (int i = 0; i < 3; i++) {
		vec4 wave = waves[i];
		float phase = dot(wave.xy, sea_pos) + wave.z * wave_time;
		h += wave.w * sin(phase);
		slope += wave.xy * wave.w * cos(phase);
	}
	float fade = 1.0 - smoothstep(30.0, 90.0, length(VERTEX.xz));
	VERTEX.y += h * fade;
	NORMAL = normalize(vec3(-slope.x * fade, 1.0, -slope.y * fade));
}

void fragment() {
	// Keep the sea outside the closed walls of the moving cargo hold.
	if (hold_half.x > 0.0) {
		vec2 r = sea_pos - ship_frame.xy;
		vec2 local = vec2(dot(r,ship_frame.zw), dot(r,vec2(-ship_frame.w,ship_frame.z)));
		if (all(lessThan(abs(local),hold_half))) { discard; }
	}
	float near_detail = 1.0 - smoothstep(22.0, 100.0, -VERTEX.z);
	vec2 noise_uv = sea_pos * vec2(0.082, 0.15);
	vec2 ripples = vec2(texture(swell, noise_uv + wave_time * vec2(0.012, -0.022)).r,
		texture(swell, noise_uv.yx * 1.36 - wave_time * vec2(0.014, 0.008)).r);
	vec2 detail = (ripples - 0.5) * 0.26 * near_detail;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * vec3(detail.x, 0.0, detail.y));
	float fresnel = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0);
	if (FRONT_FACING) {
		float z = texture(depth_texture, SCREEN_UV).r;
		vec4 bottom = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, mix(CLIP_SPACE_FAR, 1.0, z), 1.0);
		float thickness = max(VERTEX.z - bottom.z / max(bottom.w, 0.00001), 0.0);
		float deep = smoothstep(0.18, 10.8, thickness + (ripples.y - 0.5) * 0.69);
		float surf = sin(1.62 * wave_time + dot(sea_pos, vec2(1.1, 0.76)) + ripples.x * 4.0);
		float edge = 1.0 - smoothstep(0.02, 0.27 + 0.11 * surf + ripples.x * 0.48, thickness);
		float lace = smoothstep(0.32, 0.79, ripples.y + edge * 0.27);
		float foam = edge * lace;
		vec3 lagoon = mix(vec3(0.10, 0.40, 0.40), shallow_color, 0.34 + ripples.y * 0.23);
		vec3 water = mix(lagoon, deep_color, 0.8 * deep + 0.2 * fresnel);
		ALBEDO = mix(water, foam_color, foam);
		ALPHA = mix(0.55, 0.92, deep) + (1.0 - deep) * max(foam, fresnel) * 0.45;
	} else {
		ALBEDO = mix(vec3(0.04, 0.28, 0.38), vec3(0.2, 0.55, 0.68), 1.0 - fresnel);
		ALPHA = 0.75;
	}
	ROUGHNESS = roughness;
	SPECULAR = 0.46;
}
