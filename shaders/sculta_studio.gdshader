shader_type canvas_item;
render_mode unshaded;

uniform bool split = true;
uniform float light_level = 1.0;

float grain(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.11369, 0.1031, 0.13787));
	q += dot(q, q.yzx + 19.19);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	vec2 p = vec2(split ? fract(UV.x*2.) : UV.x, UV.y) - vec2(0.5,0.39);
	p.x *= (SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x) * (split ? 0.5 : 1.);
	float halo = exp(-7.0 * dot(p, p));
	float streak = 0.01 * sin(13.0*p.x+4.0*p.y) + 0.004*sin(p.y*21.-p.x*30.);
	vec3 color = mix(vec3(0.023,0.049,0.068), vec3(0.137,0.235,0.253), halo);
	color += (0.5 - grain(FRAGCOORD.xy)) * 0.024 + streak * halo;
	color *= 1.0 - 0.28 * smoothstep(0.28,0.52,abs(UV.x-0.5));
	COLOR = vec4(color * light_level, 1.0);
}
