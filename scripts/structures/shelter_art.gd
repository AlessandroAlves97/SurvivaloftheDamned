extends RefCounted

## All parts of each static section share a single mesh and draw call.
const Rules := preload("res://scripts/structures/build_rules.gd")
const W := Rules.WIDTH
const H := Rules.HEIGHT
const TIMBER := Color("805337")
const ROPE := Color("c59856")
const IRON := Color("485159")
const EDGE := Color("333338")
const REED := Color("b48749")
static var _cache: Dictionary[String, ArrayMesh] = {}
static var _surface := ShaderMaterial.new()
var _s := SurfaceTool.new()
var _rng := RandomNumberGenerator.new()
var _tier: int


static func mesh(kind: String, tier: int) -> ArrayMesh:
	var id := kind + str(tier)
	if not _cache.has(id):
		var maker := new()
		_cache[id] = maker._build(kind, tier)
	return _cache[id]


func _build(kind: String, tier: int) -> ArrayMesh:
	_rng.seed = 4240 + tier
	_tier = tier
	_s.begin(Mesh.PRIMITIVE_TRIANGLES)
	_s.set_smooth_group(-1)
	match kind:
		"floor": _floor()
		"roof": _roof()
		"leaf": _leaf()
		"steps": _steps()
		"fragment":
			if tier < 2:
				_block(Vector3.ZERO, Vector3(0.30,0.18,1.35), TIMBER)
			elif tier == 2:
				_block(Vector3.ZERO, Vector3(0.74,0.47,0.64), Color("928779"), 2)
			else:
				_block(Vector3.ZERO, Vector3(0.55,0.12,0.78), IRON, 3)
		_: _wall(kind)
	return _finish()


func _finish() -> ArrayMesh:
	_s.generate_normals()
	if not _surface.shader:
		_surface.shader = preload("res://shaders/shelter.gdshader")
	_s.set_material(_surface)
	return _s.commit()


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color, material: int) -> void:
	var w := a.distance_to(b)
	var h := a.distance_to(d)
	_s.set_color(tint.srgb_to_linear())
	_s.set_uv2(Vector2(material, 0))
	for i in [0, 3, 2, 0, 2, 1]:
		_s.set_uv(Vector2(w if i in [1,2] else 0.0, h if i > 1 else 0.0))
		_s.add_vertex([a,b,c,d][i])


func _block(p: Vector3, size: Vector3, tint: Color, mat := 0, axes := Basis.IDENTITY) -> void:
	var x := axes.x * size.x * 0.5
	var y := axes.y * size.y * 0.5
	var z := axes.z * size.z * 0.5
	var color := tint.darkened(_rng.randf_range(0.0,0.13))
	for side: float in [-1.0, 1.0]:
		var a := x*side
		var b := y*side
		var c := z*side
		_quad(p+c-a-y,p+c+a-y,p+c+a+y,p+c-a+y,color,mat)
		_quad(p+a+c-y,p+a-c-y,p+a-c+y,p+a+c+y,color.darkened(0.07),mat)
		_quad(p+b-x+c,p+b+x+c,p+b+x-c,p+b-x-c,color.lightened(0.04),mat)


func _beam(a: Vector3, b: Vector3, width: float, depth: float, tint: Color, mat := 0) -> void:
	var along := (b-a).normalized()
	var normal := Vector3.BACK if absf(along.z) < 0.98 else Vector3.UP
	var across := along.cross(normal).normalized()
	_block((a+b)*0.5, Vector3(width,a.distance_to(b),depth),tint,mat,Basis(across,along,across.cross(along)))


func _floor() -> void:
	# A raised deck with rough piers sunk into uneven ground.
	if _tier < 2:
		for i in 13:
			var x := (i-6)*W/13.0
			_beam(Vector3(x,-0.074,-1.599),Vector3(x,-0.074,1.599),W/13.0-0.006,0.145,Color("ac784e"))
		for x in [-1.41,0,1.41]:
			_beam(Vector3(x,-0.24,-1.58),Vector3(x,-0.24,1.58),0.19,0.19,TIMBER)
			for z in [-1.4,1.4]:
				_block(Vector3(x,-0.54,z),Vector3(0.23,0.88,0.23),TIMBER)
		for i in 4:
			var rot := Basis(Vector3.UP,i*PI/2)
			var z := rot.z*1.51
			for j in _tier+1:
				var start := z - Vector3.UP*(0.19+j*0.17)
				_beam(start-rot.x*1.57,start+rot.x*1.57,0.16,0.18,TIMBER)
	else:
		_block(Vector3(0,-0.51,0),Vector3(3.15,0.94,3.15),EDGE,2)
		for i in 4:
			var rot := Basis(Vector3.UP,i*PI/2)
			for j in 5:
				for row in 3:
					_block(rot*Vector3(0.635*(j-2),-0.16-0.31*row,1.52),Vector3(0.626,0.30,0.15),
						Color("928779") if _tier == 2 else IRON, _tier, rot)
		for x in 5:
			for z in 5:
				_block(Vector3((x-2)*0.64,-0.04,(z-2)*0.64),Vector3(0.632,0.08,0.632),
					Color("a29883") if _tier == 2 else Color("66707a"), _tier)


func _wall(kind: String) -> void:
	var opening := kind != "wall"
	var header := 2.19 if kind == "door" else 2.10
	if opening:
		for sign_x in [-1,1]:
			_panel(Vector2(1.12*sign_x,H*0.5),Vector2(0.82,H))
		_panel(Vector2(0,(H+header)*0.5),Vector2(1.45,H-header))
		if kind == "window":
			_panel(Vector2(0,0.5),Vector2(1.45,1.0))
	else:
		_panel(Vector2(0,H*0.5),Vector2(3.04,H))
	var trim := IRON if _tier == 3 else TIMBER
	var mat := 3 if _tier == 3 else 0
	for x in [-1.52,1.52]:
		_block(Vector3(x,H*0.5,0),Vector3(0.15,H,0.19),trim,mat)
		if _tier < 2:
			for y in [0.22,2.42]:
				for j in 3:
					_block(Vector3(x,y+j*0.032,0),Vector3(0.166,0.027,0.205),ROPE,1)
	if opening:
		for x in [-0.72,0.72]:
			_block(Vector3(x,H*0.5,0),Vector3(0.13,H,0.21),trim,mat)
		_beam(Vector3(-0.81,header+0.045,0),Vector3(0.81,header+0.045,0),0.12,0.23,trim,mat)
		if kind == "window":
			_beam(Vector3(-0.83,1.0,0),Vector3(0.83,1.0,0),0.12,0.30,trim,mat)
	for y in [0.09,H-0.09]:
		if kind == "door" and y < 1:
			continue
		_beam(Vector3(-1.5,y,0),Vector3(1.5,y,0),0.135,0.185,trim,mat)


func _panel(center: Vector2, size: Vector2) -> void:
	var x0 := center.x-size.x*0.5
	var y0 := center.y-size.y*0.5
	_block(Vector3(center.x,center.y,0), Vector3(size.x,size.y,0.086),Color("473728"),0)
	if _tier == 0:
		var rows := ceili(size.y/0.44)
		var step := size.y/rows
		# Bundles of reeds overlapped like shingles on both faces.
		for side in [-1,1]:
			for j in rows:
				var y := y0+step*j
				var n := ceili(size.x/0.18)
				for i in n:
					var a := x0+size.x*i/n
					var b := x0+size.x*(i+1)/n
					var drop := _rng.randf_range(0.01,0.074) if j > 0 else 0.0
					var tint := REED.lightened(_rng.randf_range(0.0,0.18))
					_quad(Vector3(a,y-drop,0.087*side),Vector3(b,y-drop*0.54,0.087*side),
						Vector3(b,y+step,0.046*side),Vector3(a,y+step,0.046*side),tint,1)
				_beam(Vector3(x0,y+step*0.6,side*0.074),Vector3(x0+size.x,y+step*0.6,side*0.074),0.027,0.029,Color("815531"))
	elif _tier == 1:
		var n := ceili(size.x/0.21)
		for i in n:
			_block(Vector3(x0+(i+0.5)*size.x/n,center.y,0), Vector3(size.x/n-0.005,size.y,0.125),Color("a57147"))
		for side in [-1,1]:
			_beam(Vector3(x0,y0+0.08,side*0.083),Vector3(x0+size.x,y0+size.y-0.08,side*0.083),0.125,0.054,Color("6f4a33"))
	elif _tier == 2:
		var n := ceili(size.y/0.29)
		for row in n:
			var a := x0
			while a < x0+size.x-0.01:
				var length := minf(_rng.randf_range(0.38,0.76),x0+size.x-a)
				if x0+size.x-a-length < 0.19:
					length = x0+size.x-a
				_block(Vector3(a+length*0.5,y0+(row+0.5)*size.y/n,0),
					Vector3(length-0.009,size.y/n-0.012,_rng.randf_range(0.137,0.17)),Color("9c9282"),2)
				a += length
	else:
		var n := ceili(size.x/0.78)
		var rows := ceili(size.y/0.82)
		for j in rows:
			for i in n:
				var mid := Vector3(x0+(i+0.5)*size.x/n,y0+(j+0.5)*size.y/rows,0)
				_block(mid,Vector3(size.x/n-0.008,size.y/rows-0.01,0.144),Color("606c72"),3)
				for x in [-1,1]:
					for y in [-1,1]:
						_block(mid+Vector3(x*(size.x/n*0.5-0.055),y*(size.y/rows*0.5-0.055),0),Vector3(0.032,0.032,0.165),EDGE,3)


func _leaf() -> void:
	var metal := _tier == 3
	for i in 7:
		_block(Vector3(-0.55+i*0.183,1.08,0), Vector3(0.178,2.14,0.088),
			IRON if metal else Color("965e38"),3 if metal else 0)
	for side in [-1,1]:
		for y in [0.33,1.83]:
			_beam(Vector3(-0.64,y,0.062*side),Vector3(0.64,y,0.062*side),0.116,0.042,
				Color("64422b") if _tier == 0 else EDGE,0 if _tier == 0 else 3)
			for x in [-0.53,0.53]:
				_block(Vector3(x,y,0.09*side),Vector3.ONE*0.036,IRON,3)
		_beam(Vector3(-0.56,0.39,0.063*side),Vector3(0.56,1.78,0.063*side),0.105,0.038,TIMBER if not metal else EDGE,3 if metal else 0)
		_block(Vector3(0.48,1.04,0.062*side),Vector3(0.11,0.21,0.04),EDGE,3)
		_block(Vector3(0.48,1.04,0.112*side),Vector3(0.07,0.14,0.064),Color("b48550"),3)


func _roof() -> void:
	var dye: Color = [Color("cd994c"),Color("986243"),Color("81796d"),IRON][_tier]
	var mat: int = [1,0,2,3][_tier]
	for k in 4:
		var rot := Basis(Vector3.UP,k*PI/2)
		var foot := rot.z*1.60 + Vector3.UP*H
		var peak := Vector3.UP*(H+1.13)
		_quad(foot-rot.x*1.6,foot+rot.x*1.6,peak+rot.x*0.01,peak-rot.x*0.01,TIMBER,0)
		_beam(foot-rot.x*1.6,foot+rot.x*1.6,0.13,0.135,TIMBER)
		_beam(foot-rot.x*1.6,peak,0.13,0.13,TIMBER)
		_beam(foot,peak,0.1,0.11,TIMBER)
		var n := 7 if _tier == 0 else 5
		for j in n:
			var extent := 1.60*(1.0-float(j)/n)
			var pieces := ceili(extent * (11 if _tier == 0 else 3))
			var next := maxf(0.01,extent-1.60/n)
			for i in pieces:
				var u := float(i)/pieces*2.0-1.0
				var v := float(i+1)/pieces*2.0-1.0
				var lip := _rng.randf_range(0.015,0.087) if _tier == 0 else 0.024
				var low := foot.lerp(peak,float(j)/n)+rot.z*lip+Vector3.UP*0.104
				var high := foot.lerp(peak,float(j+1)/n)+Vector3.UP*0.073
				_quad(low+rot.x*extent*u,low+rot.x*extent*v,high+rot.x*next*v,high+rot.x*next*u,dye.darkened(_rng.randf_range(0.0,0.17)),mat)
		_beam(foot-rot.x*1.6+Vector3.UP*0.10,peak+Vector3.UP*0.105,0.115,0.115,dye,mat)


func _steps() -> void:
	var material := 0 if _tier < 2 else _tier
	var color: Color = [TIMBER,Color("926043"),Color("958875"),IRON][_tier]
	for x in [-0.55,0.55]:
		_beam(Vector3(x,-0.13,0.04),Vector3(x,-1.03,1.43),0.11,0.18,color,material)
	for i in 5:
		var y := -0.18 * (i+1)
		var z := 0.185 + 0.276*i
		_block(Vector3(0,y-0.045,z), Vector3(1.35,0.09,0.29),color.lightened(0.07),material)
		_block(Vector3(0,y+0.025,z-0.126), Vector3(1.30,0.14,0.035),color,material)
