shader_type sky;

uniform sampler2D cloud_noise : repeat_enable, filter_linear_mipmap;
uniform float wind_time;
uniform float night_factor : hint_range(0.0, 1.0) = 0.0;
uniform vec3 sun_direction = vec3(0.0, 1.0, -0.3);
uniform vec3 moon_direction = vec3(0.0, -0.5, -0.92);

float random_in_cell(vec2 cell) {
	vec3 p = fract(vec3(cell.xyx) * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

vec3 stars(vec2 uv) {
	vec2 grid = uv * vec2(380.0, 180.0);
	vec2 cell = floor(grid);
	float seed = random_in_cell(cell);
	vec2 center = vec2(random_in_cell(cell + 17.0), random_in_cell(cell + 43.0));
	center = mix(vec2(0.22), vec2(0.78), center);
	float distance_from_center = length(fract(grid) - center);
	float radius = mix(0.065, 0.14, random_in_cell(cell + 69.0));
	float edge = min(fwidth(distance_from_center), 0.14);
	float point = 1.0 - smoothstep(radius * 0.4, radius + edge, distance_from_center);
	float brightness = mix(0.25, 0.92, random_in_cell(cell + 89.0));
	vec3 tint = mix(vec3(0.58, 0.75, 1.0), vec3(1.0, 0.89, 0.71), random_in_cell(cell + 97.0));
	return point * brightness * tint * (1.0 - step(0.05, seed));
}

float crater(vec2 point, vec2 center, float radius) {
	return 1.0 - smoothstep(radius * 0.4, radius, distance(point, center));
}

void sky() {
	float altitude = clamp(EYEDIR.y, 0.0, 1.0);
	vec3 horizon = mix(vec3(0.62, 0.78, 0.88), vec3(0.075, 0.115, 0.20), night_factor);
	vec3 zenith = mix(vec3(0.18, 0.45, 0.78), vec3(0.012, 0.022, 0.06), night_factor);
	float dusk = 4.0 * night_factor * (1.0 - night_factor);
	float east_west = smoothstep(-0.65, 1.0, dot(EYEDIR, sun_direction));
	horizon = mix(horizon, vec3(1.0, 0.55, 0.31), dusk * (0.58 + 0.40 * east_west));
	zenith = mix(zenith, vec3(0.095, 0.24, 0.48), dusk);
	vec3 color = mix(horizon, zenith, pow(altitude, 0.51));
	color += vec3(0.22, 0.06, 0.03) * dusk * exp(-5.4 * altitude);
	vec3 nadir = mix(vec3(0.02, 0.12, 0.22), vec3(0.007, 0.018, 0.038), night_factor);
	color = mix(color, nadir, smoothstep(0.0, 0.55, -EYEDIR.y));

	float sky_visibility = smoothstep(-0.015, 0.03, EYEDIR.y);
	float sun_alignment = dot(EYEDIR, sun_direction);
	float sun_disc = smoothstep(0.99979, 0.99992, sun_alignment);
	float sun_halo = exp((sun_alignment - 1.0) * 27.0);
	color += vec3(1.0, 0.80, 0.56) * (sun_disc + sun_halo * 0.28) * (1.0 - night_factor) * sky_visibility;

	float moon_alignment = dot(EYEDIR, moon_direction);
	float moon_halo = exp((moon_alignment - 1.0) * 130.0);
	color += vec3(0.25, 0.37, 0.68) * moon_halo * 0.24 * night_factor * sky_visibility;

	if (!AT_CUBEMAP_PASS && night_factor > 0.0) {
		float stars_visibility = smoothstep(0.45, 1.0, night_factor) * smoothstep(0.025, 0.19, EYEDIR.y);
		color += stars(SKY_COORDS) * stars_visibility;

		vec3 moon_right = normalize(cross(vec3(0.0, 1.0, 0.0), moon_direction));
		vec3 moon_up = cross(moon_direction, moon_right);
		vec2 moon_point = vec2(dot(EYEDIR, moon_right), dot(EYEDIR, moon_up)) / 0.024;
		float moon_radius = length(moon_point);
		float moon_disc = (1.0 - smoothstep(0.92, 1.0, moon_radius)) * step(0.0, moon_alignment);
		if (moon_disc > 0.0) {
			float surface = 1.0 - 0.26 * crater(moon_point, vec2(-0.30, 0.26), 0.45);
			surface -= 0.19 * crater(moon_point, vec2(0.22, -0.28), 0.33);
			surface -= 0.13 * crater(moon_point, vec2(0.55, 0.32), 0.26);
			color = mix(color, vec3(0.89, 0.94, 1.0) * surface, moon_disc * night_factor * sky_visibility);
		}
	}

	// Project a thin, wind-driven layer onto the sky. Leave the cubemap inexpensive.
	if (!AT_CUBEMAP_PASS && EYEDIR.y > 0.0) {
		vec2 uv = EYEDIR.xz * 0.22 / (EYEDIR.y + 0.08);
		vec2 wind = vec2(0.0015, -0.0005) * wind_time;
		float field = texture(cloud_noise, uv + wind).r * 0.72;
		field += texture(cloud_noise, 3.4 * uv + wind * 1.9).r * 0.28;
		float opacity = smoothstep(0.515, 0.68, field) * smoothstep(0.0, 0.105, altitude);
		vec3 lit = mix(vec3(0.98, 0.98, 0.94), vec3(0.085, 0.13, 0.22), night_factor);
		lit = mix(lit, vec3(1.0, 0.62, 0.43), dusk * (0.56 + 0.44 * east_west));
		vec3 shade = mix(vec3(0.54, 0.68, 0.81), vec3(0.05, 0.072, 0.14), night_factor);
		vec3 cloud = mix(lit, shade, smoothstep(0.58, 0.79, field));
		color = mix(color, cloud, opacity * (0.86 - night_factor * 0.34));
	}
	COLOR = color;
}
