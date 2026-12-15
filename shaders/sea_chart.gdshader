shader_type canvas_item;
render_mode unshaded;

// Paper occupies the same logical coordinates as the engraved frame.
uniform vec2 sheet_size;
uniform sampler2D survey : filter_linear, repeat_disable;
uniform vec2 atlas_center;
uniform float atlas_scale;
uniform float pixels_per_m;
uniform vec2 grid_offset;
uniform vec2 wave_offset;

float hash21(vec2 cell) {
	vec3 p = fract(cell.xyx * vec3(0.1031,0.11369,0.13787));
	p += dot(p, p.yzx + 19.19);
	return fract((p.x + p.y) * p.z);
}

float wash(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash21(cell), hash21(cell+vec2(1,0)), f.x),
			mix(hash21(cell+vec2(0,1)), hash21(cell+1.), f.x), f.y);
}

float line_at(float d, float width) {
	return 1. - smoothstep(width, width + 1., abs(d));
}

vec3 paint(vec3 paper, vec2 p, float clouds, float grit) {
	// Survey coordinates are independent of paper texture, camera and zoom.
	vec2 map_uv = atlas_center + p * atlas_scale;
	vec2 mark = texture(survey, map_uv).rg;
	float value = mark.r / max(mark.g, 0.001);
	float width = clamp(fwidth(value) * 1.26, .0028, .042);
	float edge = smoothstep(0.03, 1.06, mark.g + (clouds - 0.5) * .55 + (grit - .5) * .28);
	if (mark.g < .01) {
		return paper;
	}
	float level = value + .004 * (grit - 0.5);
	float shoal = smoothstep(.46,.685,level);
	vec3 ink = mix(vec3(.090,.222,.271),vec3(.265,.512,.533),smoothstep(.06,.53,level));
	ink = mix(ink,vec3(.60,.726,.624),shoal);
	// Broken depth contours and a second line of surf outside the coast.
	float contour = abs(fract(level * 26. + clouds * .08) - .5);
	ink *= 1. - .17 * (1. - smoothstep(.015,.066,contour)) * smoothstep(.32,.51,clouds);
	ink += vec3(.19,.16,.108) * (1. - smoothstep(.001,.005,abs(level-.654)));
	// Paired wave engravings stay fixed to visited water while panning.
	vec2 waves = (p / pixels_per_m + wave_offset) / vec2(12.,9.);
	waves.x += .5 * mod(floor(waves.y),2.);
	float scatter = hash21(mod(floor(waves),vec2(16.)));
	vec2 nib = (fract(waves) - .5 + .32 * (scatter-.5)) * vec2(12.,9.) * pixels_per_m;
	float ripple = 1.28 * cos(nib.x * .54);
	float crest = line_at(nib.y - ripple, .34) * (1. - smoothstep(10.,15.,abs(nib.x)));
	crest += line_at(nib.y - ripple - 4., .15) * (1. - smoothstep(4.,9.,abs(nib.x)));
	ink += vec3(.29,.28,.19) * crest * smoothstep(3.,6.,pixels_per_m) * step(.53, scatter) * (1. - shoal);
	float coast = .6875;
	vec3 land = mix(vec3(.856,.69,.402), vec3(.471,.485,.249),smoothstep(.70,.811,level));
	land = mix(land,vec3(.313,.352,.182),smoothstep(.81,1.,level));
	float ridges = fract(level * 31. + .27 * clouds);
	land *= 1. - smoothstep(.88,1.,ridges) * .19;
	ink = mix(ink,land,smoothstep(coast - width,coast + width,level));
	ink = mix(ink,vec3(.197,.142,.078),1. - smoothstep(.45*width,1.29*width,abs(level-coast)));
	ink *= .95 + .19 * clouds + .14*(grit-.5);
	ink *= mix(vec3(1.),paper,0.22);
	ink += .07 * (1.-edge);
	return mix(paper,ink,edge);
}

void fragment() {
	vec2 pixel = UV * sheet_size;
	vec2 half_sheet = sheet_size * 0.5 - vec2(23.,18.);
	vec2 p = pixel - sheet_size * 0.5;
	vec2 sides = half_sheet - abs(p);
	float fiber = hash21(floor(pixel * 1.25));
	float small = wash(pixel * .27);
	float broad = wash(pixel * .012);
	float clouds = .59*broad + .41*wash(pixel * .042);
	float edge = min(sides.x,sides.y);
	float corners = max(0.,24. - sides.x - sides.y);
	float torn = edge - corners - 7.*(clouds-.5) - 4.*(small-.5) - 2.5*(fiber-.5);
	float burn = smoothstep(0.,19.,torn);
	vec3 base = mix(vec3(.382,.196,.074), vec3(.934,.811,.575), burn);
	base += (clouds - .5)*vec3(.175,.211,.225);
	base += (small-.5)*.045 + (fiber-.5)*.068;
	base -= (1.-smoothstep(0.,104.,edge)) * vec3(.105,.137,.136);
	base -= vec3(.14,.126,.09) * (1. - smoothstep(.13,.33,clouds));
	// Creases at the quarter folds. Different light on each side.
	vec2 fold = (fract(p / (half_sheet * vec2(.50,1.0)) + .5) - .5) * half_sheet * vec2(.5,1.);
	fold += (broad-.5)*3. + (small-.5)*.88;
	float crease = abs(fold.x)<abs(fold.y) ? fold.x : fold.y;
	float relief = (line_at(crease-1.6,.4)-line_at(crease,.85)) * .065 - .038*line_at(crease,4.);
	vec3 paper = base;
	if (edge > 23.) {
		vec2 world = p / pixels_per_m + grid_offset;
		vec2 grid = abs(fract(world / 25. + .5)-.5)*25.*pixels_per_m;
		paper = paint(base,p,clouds,fiber);
		paper -= .062 * line_at(min(grid.x,grid.y),.02);
		// Leave room for the cartouche and the key.
		float clear = smoothstep(23.,38.,edge) * smoothstep(28.,66.,sides.y);
		float margin = pixel.y < sheet_size.y * .5 ? 221. : 183.;
		float inset = (1. - smoothstep(margin,margin+42.,abs(p.x)));
		clear *= mix(1.,smoothstep(70.,95.,sides.y),inset);
		float scale_mark = length((pixel-vec2(sheet_size.x-151.,80.))*vec2(.37,1.));
		clear *= smoothstep(27.,50.,scale_mark);
		paper = mix(base,paper,clear);
	}
	paper += relief;
	float alpha = smoothstep(-.8,.8,torn);
	float shadow = .57*(1. - smoothstep(0.,18.,-edge+3.));
	COLOR = vec4(mix(vec3(.065,.027,.007),paper,alpha),max(alpha,shadow));
}
