shader_type canvas_item;
render_mode unshaded;

uniform float light_level = 1.0;

float hash(vec2 cell) {
	vec3 p = fract(vec3(cell.xyx) * vec3(0.1031, 0.11369, 0.13787));
	p += dot(p, p.yzx + 19.19);
	return fract((p.x + p.y) * p.z);
}

void fragment() {
	vec2 p = UV;
	vec3 water = mix(vec3(0.017,0.045,0.091),vec3(0.058,0.238,0.29),pow(1.0-p.y,1.45));
	float line = (p.x - 0.5) / (1.0 + p.y) + p.y * 0.18;
	float shafts = sin(53.0 * line + sin(19.0 * line)) + 0.5 * sin(137.0 * line);
	water += vec3(0.004,0.018,0.021) * shafts * pow(1.0 - p.y, 2.0);
	vec2 grid = p * vec2(33.0,18.0);
	vec2 cell = floor(grid);
	vec2 delta = fract(grid) - (0.12 + 0.76 * vec2(hash(cell),hash(cell.yx)));
	float grain = hash(cell + 71.0);
	float fleck = 1.0 - smoothstep(0.002,0.02+0.046*grain,length(delta));
	water += vec3(0.18,0.31,0.37) * fleck * pow(grain,5.0);
	water *= 1.0 - 0.56 * dot(2.0 * p - 1.0, p - 0.5);
	COLOR = vec4(water * light_level,1.0);
}
