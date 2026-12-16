shader_type canvas_item;
render_mode unshaded;

uniform sampler2D kraken : filter_linear, repeat_disable;
uniform float reveal : hint_range(0.0, 1.0) = 1.0;
uniform vec2 crop = vec2(1.0);
uniform float shade : hint_range(0.0, 1.0) = 0.0;

const vec2 ART_SIZE = vec2(1672.0, 941.0);

// Replace the whole curl, including its bright rim. The fixed root meets
// the rig below the patch. The center of the arch is already clear water.
float water_mask(vec2 p) {
	float sides = smoothstep(1100.0, 1142.0, p.x) * (1.0 - smoothstep(1399.0, 1426.0, p.x));
	float top = 0.0013 * (p.x - 1240.0) * (p.x - 1240.0);
	float bottom = mix(165.0, 178.0, smoothstep(1200.0, 1310.0, p.x));
	float height = smoothstep(3.0, 26.0, p.y - top) * (1.0 - smoothstep(bottom, 204.0, p.y));
	float opening = length((p - vec2(1256.0, 150.0)) / vec2(48.0, 66.0));
	return sides * height * smoothstep(0.45, 1.0, opening);
}

vec3 surface_water(vec2 p, float detail, vec3 light) {
	float depth = p.y / 200.0;
	float dx = p.x - 1310.0 + p.y * 0.35;
	float sun = exp(-0.000044 * dx * dx);
	vec3 sea = mix(vec3(0.34, 0.54, 0.58), vec3(0.16, 0.34, 0.37), depth);
	sea += vec3(0.56, 0.47, 0.43) * sun * exp(-depth * 1.48);
	sea += max(detail, -0.036) * (1.0 - smoothstep(67.0, 118.0, p.y));
	return mix(sea, light * (0.62 + 0.37 * sun), smoothstep(78.0, 164.0, p.y) * 0.58);
}

// The openings in the waves drift at different speeds. Each beam spreads
// with depth and breaks up into narrower streaks near the surface.
float shafts(vec2 p, float t) {
	float slope = (p.x - 1310.0) / (p.y + 306.0);
	float left = slope + 0.62 + 0.082 * sin(t * 0.39);
	float center = slope + 0.11 + 0.051 * sin(t * 0.51 + 0.8);
	float right = slope - 0.34 + 0.063 * sin(t * 0.30 + 2.3);
	float fan = 0.64 * exp(-92.0 * left * left) + exp(-149.0 * center * center)
		+ 0.57 * exp(-125.0 * right * right);
	float glints = 0.5 + 0.29 * sin(84.0 * slope + 1.1 * t) + 0.21 * sin(182.0 * slope - 0.78 * t);
	return fan * (0.43 + glints) * exp(-0.0044 * p.y);
}

void fragment() {
	// Keep the wreck in frame on narrow displays and preserve the surface on wide ones.
	vec2 uv = (UV - vec2(0.56, 0.08)) * crop + vec2(0.56, 0.08);
	vec3 wreck = texture(TEXTURE, uv).rgb;
	float t = TIME * 0.34;
	float depth = uv.y;
	float ray = (uv.x - 0.78) / (depth + 0.28);
	float bands = sin(ray * 21.0 + t) + 0.45 * sin(ray * 39.0 + 1.7 * t) + 0.31 * sin(ray * 94.0 - t);
	// Both arms are rendered together at the scale of the original artwork.
	vec2 p = uv * ART_SIZE;
	vec4 arm = vec4(0.0);
	if (p.x > 1050.0 && p.x < 1434.0 && p.y < 280.0) {
		arm = texture(kraken, (p - vec2(1050.0, 0.0)) / vec2(384.0, 640.0));
		if (p.y < 204.0 && p.x > 1100.0) {
			// Borrow the wavelets to the left of the arm and the light inside
			// the arch. Neither sample crosses the painted silhouette.
			vec2 wave = vec2(p.x - 300.0, p.y * 0.78);
			float foam = texture(TEXTURE, wave / ART_SIZE).g;
			float nearby = texture(TEXTURE, (wave + vec2(-3.0, 4.0)) / ART_SIZE).g;
			vec2 shaft = vec2(1251.0 + 40.0 * sin(0.022 * (p.x - 1251.0)),
						101.0 + (p.y - 90.0) * 0.72 - 0.05 * abs(p.x - 1251.0));
			vec3 light = texture(TEXTURE, shaft / ART_SIZE).rgb;
			wreck = mix(wreck, surface_water(p, foam - nearby, light), water_mask(p));
		}
		arm *= 1.0 - smoothstep(183.0, 222.0, p.y);
	} else if (p.x > 1320.0 && p.y > 380.0 && p.y < 740.0) {
		arm = texture(kraken, (p - vec2(1320.0, 100.0)) / vec2(384.0, 640.0));
		arm *= 1.0 - smoothstep(596.0, 696.0, p.y);
	}
	// The transparent viewport has already premultiplied the antialiased edges.
	wreck = wreck * (1.0 - arm.a) + arm.rgb;
	float glow = exp(-3.2 * abs(uv.x - 0.77 + 0.4 * depth) - 3.0 * depth);
	float ripple = bands * 0.085 + 0.04 * sin(t * 1.3 - depth * 3.2);
	// Light travels through suspended silt, occluded by the dark hull and arms.
	wreck *= 0.92 + ripple * smoothstep(0.03, 0.39, wreck.g);
	wreck += vec3(0.56, 0.83, 0.87) * glow * (0.05 + ripple) * smoothstep(0.02, 0.28, wreck.g);
	if (p.x > 550.0 && p.y < 585.0) {
		float lit = smoothstep(0.08, 0.42, wreck.g) * (1.0 - 0.88 * arm.a);
		float fade = smoothstep(550.0, 800.0, p.x) * (1.0 - smoothstep(420.0, 585.0, p.y));
		wreck += vec3(0.21, 0.28, 0.29) * shafts(p, TIME) * lit * fade;
	}
	vec3 deep = vec3(0.004, 0.012, 0.017) + vec3(0.08, 0.18, 0.20) *
		exp(-5.5 * abs(UV.x - 0.5 + 0.1 * UV.y) - 3.0 * UV.y) * (1.0 + 0.14 * bands);
	float edge = smoothstep(0.12, 0.66, UV.x + 0.07 * (1.0 - UV.y));
	wreck *= mix(0.55, 1.0, edge);
	COLOR = vec4(mix(deep, wreck, reveal) * (1.0 - 0.76 * shade), 1.0);
}
