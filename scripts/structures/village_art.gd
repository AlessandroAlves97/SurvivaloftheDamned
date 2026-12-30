extends "res://scripts/structures/shelter_art.gd"

## Fixed scenery, built once per design. Shares the plank, thatch, metal and masonry
## finishes of the player's shelters, without their sockets or damage components.
const Site := preload("res://scripts/world/harbor_site.gd")
const OAK := Color("593621")
const PINE := Color("b17f51")
const LIME := Color("dac69c")
const SLATE := Color("535257")
const RUST := Color("a3432d")
const CANVAS := Color("ddc198")
const STONE := Color("857d6c")
static var _designs: Dictionary[String, ArrayMesh] = {}


static func design(kind: String) -> ArrayMesh:
	if not _designs.has(kind):
		var maker := new()
		_designs[kind] = maker._draw(kind)
	return _designs[kind]


func _draw(kind: String) -> ArrayMesh:
	_rng.seed = kind.hash()
	_s.begin(Mesh.PRIMITIVE_TRIANGLES)
	_s.set_smooth_group(-1)
	if kind == "cage":
		_cage()
	elif kind == "pier":
		_pier()
	else:
		var shop := kind in ["provisions", "smithy"]
		_house(kind, shop)
		if shop:
			_market(kind == "provisions")
		else:
			_room(kind)
	return _finish()


# Bands of a turned wooden or hammered shape.
func _round(p: Vector3, rings: Array, tint: Color, mat := 0, n := 10, axes := Basis.IDENTITY) -> void:
	for i in n:
		var a := axes * Vector3(cos(i*TAU/n),0,sin(i*TAU/n))
		var b := axes * Vector3(cos((i+1)*TAU/n),0,sin((i+1)*TAU/n))
		var color := tint.darkened(_rng.randf_range(0.0,0.095))
		for j in range(1,rings.size()):
			var r: Vector2 = rings[j-1]
			var t: Vector2 = rings[j]
			var lo := p + axes.y*r.y
			var hi := p + axes.y*t.y
			_quad(lo+b*r.x,lo+a*r.x,hi+a*t.x,hi+b*t.x,color,mat)


func _barrel(p: Vector3) -> void:
	_round(p,[Vector2(.31,0),Vector2(.37,.44),Vector2(.31,.91),Vector2(.002,.91)],PINE,0,14)
	for y in [.1,.35,.58,.82]:
		var r := .384 if absf(y-.46) < .2 else .341
		_round(p,[Vector2(r,y-.032),Vector2(r,y+.032)],EDGE,3,14)


func _house(kind: String, shop: bool) -> void:
	var lodge := kind == "lodge"
	var stone := kind == "smithy"
	var light := kind in ["cottage", "provisions"]
	for i in 18:
		_block(Vector3((i-8.5)*.25,-.075,0),Vector3(.246,.15,4.55),PINE)
	for side: float in [-1.0,1.0]:
		var x := 2.2*side
		for z in [-2.2,2.2]:
			_block(Vector3(x,1.17,z),Vector3(.19,3.18,.19),OAK)
		for y in [-.15,2.55]:
			_block(Vector3(x,y,0),Vector3(.21,.21,4.53),TIMBER)
			_block(Vector3(0,y,side*2.2),Vector3(4.5,.21,.21),TIMBER)
		# Shuttered side windows and lintel.
		for i in 12:
			var y := (i+.5)*.214
			var tint := LIME if light else PINE
			if i in range(5,10):
				for k in [-1,1]:
					_block(Vector3(x,y,k*1.39),Vector3(.12,.211,1.54),tint)
			else:
				_block(Vector3(x,y,0),Vector3(.12,.211,4.36),tint)
			if i < 4:
				_block(Vector3(0,y*.5-.46,side*2.16),Vector3(4.38,.127,.12),STONE,2)
			_block(Vector3(side*1.1,y,-2.2),Vector3(2.19,.211,.13),tint)
			if not shop:
				_block(Vector3(side*1.49,y,2.2),Vector3(1.41,.211,.13),tint)
		for z in [-.66,.66]:
			_block(Vector3(x,1.58,z),Vector3(.21,1.24,.12),OAK)
			_block(Vector3(x+side*.11,1.59,z*1.45),Vector3(.09,1.0,.5),TIMBER)
		for y in [1.07,2.12]:
			_block(Vector3(x,y,0),Vector3(.32,.12,1.53),PINE)
		if not shop:
			_block(Vector3(.79*side,1.22,2.21),Vector3(.17,2.55,.23),OAK)
			_beam(Vector3(.86*side,.29,2.29),Vector3(2.11*side,2.43,2.29),.124,.105,TIMBER)
		_beam(Vector3(x,1.94,2.34),Vector3(x*.74,2.52,2.34),.12,.11,OAK)
		# Overlapping roof courses, ragged eaves and rafters.
		var a := Vector3(0,4.1,0)
		var b := Vector3(side*2.79,2.42,0)
		for z in [-2.75,-2.2,0.0,2.2,2.75]:
			_beam(a+Vector3.BACK*z,b+Vector3.BACK*z,.17,.18,OAK)
		for i in 7:
			var start := a.lerp(b,i/7.0)
			var stop := a.lerp(b,(i+1.0)/7.0)
			var tile := SLATE if stone else (Color("914b35") if lodge else REED)
			for j in 14:
				var offset := Vector3(0,.115,(j-6.5)*.39)
				_beam(start+offset,stop+offset+Vector3(side*_rng.randf_range(.045,.135),.012,0),
					.126,.398,tile.darkened(_rng.randf_range(0,.18)),2 if stone or lodge else 1)
		for i in 9:
			var half := 2.18-i*.238
			_block(Vector3(0,2.68+i*.15,side*2.2),Vector3(2*half,.15,.13),PINE)
		_block(Vector3(0,3.23,side*2.32),Vector3(.15,1.37,.13),OAK)
		for k in [-1,1]:
			_beam(Vector3(0,2.61,side*2.32),Vector3(k*1.32,3.24,side*2.32),.12,.12,TIMBER)
	_block(Vector3(0,4.23,0),Vector3(.24,.19,5.78),OAK)
	_block(Vector3(0,2.4,2.23),Vector3(4.53,.27,.2),TIMBER)
	if stone:
		for i in 13:
			_block(Vector3(-1.39,2.4+i*.2,-1.21),Vector3(.68,.19,.72),STONE,2)
		_block(Vector3(-1.39,4.96,-1.21),Vector3(.83,.18,.85),SLATE,2)
	if lodge:
		_beacon()
	if not shop:
		for j in 5:
			_block(Vector3(0,-.059-.018*j,2.32+.145*j),Vector3(1.89,.11,.143),PINE,0,Basis(Vector3.RIGHT,.124))


func _beacon() -> void:
	# A covered lookout and a warm harbor light above the central house.
	_block(Vector3(0,4.05,0),Vector3(1.63,1.58,1.63),TIMBER)
	for side in [-1,1]:
		for k in [-1,1]:
			_block(Vector3(side*.77,5.04,k*.77),Vector3(.155,2.04,.155),OAK)
		for j in range(4):
			var d := j*.16
			_block(Vector3(0,4.36+d,side*.81),Vector3(1.7,.152,.13),PINE)
			_block(Vector3(side*.81,4.36+d,0),Vector3(.13,.152,1.7),PINE)
	_round(Vector3(0,4.94,0),[Vector2(.46,0),Vector2(.4,.15)],OAK,3)
	_block(Vector3(0,4.92,0),Vector3(1.95,.12,1.95),OAK)
	_round(Vector3(0,6.0,0),[Vector2(1.7,0),Vector2(.12,.94),Vector2(.045,1.35)],RUST,2,4,Basis(Vector3.UP,PI/4))
	_block(Vector3(0,5.99,0),Vector3(2.41,.13,2.41),OAK)


func _room(kind: String) -> void:
	_block(Vector3(.99,1.96,-2.03),Vector3(.06,.065,.38),IRON,3)
	_block(Vector3(1.37,2.13,2.35),Vector3(.06,.065,.33),IRON,3)
	# Beds sit to port. Leave the whole centre aisle clear for respawning.
	_block(Vector3(1.58,.72,-.97),Vector3(.88,.105,1.94),PINE)
	for z in [-1.8,-.15]:
		for x in [1.3,1.85]:
			_block(Vector3(x,.36,z),Vector3(.115,.72,.115),OAK)
	_round(Vector3(1.51,.78,-.57),[Vector2(.10,0),Vector2(.16,.2),Vector2(.08,.33),Vector2(.096,.42)],RUST,2)
	for i in 3:
		_round(Vector3(1.52,.78+.055*i,-1.47),[Vector2(.15,0),Vector2(.22,.08),Vector2(.001,.08)],LIME,2)
	# A reed runner and a fishing net drying on the back wall.
	_block(Vector3(0,.014,-.38),Vector3(1.43,.025,2.83),Color("a77b49"),1)
	for z in [-1.73,-1.63,.88,.98]:
		_block(Vector3(0,.03,z),Vector3(1.43,.012,.046),RUST,1)
	for x in [-1.97,0,1.97]:
		_block(Vector3(x,1.29,-2.08),Vector3(.13,2.62,.14),TIMBER)
	_beam(Vector3(-1.77,2,-1.94),Vector3(.65,2,-1.94),.08,.08,OAK)
	for i in 15:
		var f := i/14.0
		var x := -1.73 + f*2.34
		var dip := .78*sin(PI*f)
		var pos := Vector3(x,1.99,-1.94)
		_round(pos,[Vector2(.05,-.08),Vector2(.061,.035),Vector2(.01,.08)],RUST if i%2 else LIME,1,6)
		_beam(pos,pos+Vector3(.19,-.21-dip,0),.018,.018,ROPE,1)
		for j in range(1,6):
			var other := pos+Vector3(.19*j/5.0,-(.21+dip)*j/5.0,0)
			_beam(other,other+Vector3(.17,-.12*cos(PI*f)*j/5.0,0),.016,.016,ROPE,1)
	_barrel(Vector3(1.64,0,1.57))
	if kind == "lodge":
		_barrel(Vector3(-1.6,0,1.58))


func _market(food: bool) -> void:
	# Open counter, shaded by a scalloped canvas or a heavy lean-to.
	_block(Vector3(0,2.58,1.13),Vector3(4.51,.16,.14),OAK)
	_block(Vector3(-1.23,2.42,1.13),Vector3(.032,.31,.032),EDGE,3)
	for side: float in [-1.0,1.0]:
		_block(Vector3(side*1.97,1.1,3.21),Vector3(.12,2.72,.12),TIMBER)
		_beam(Vector3(side*1.97,1.8,3.21),Vector3(side*1.97,2.5,2.37),.09,.09,OAK)
		_barrel(Vector3(side*1.58,0,-1.54))
	_block(Vector3(0,2.34,3.21),Vector3(4.53,.14,.16),OAK)
	for j in 13:
		var x := (j-6)*.356
		var col := (RUST if j%2 == 0 else CANVAS) if food else TIMBER
		_beam(Vector3(x,2.79,2.26),Vector3(x,2.34,3.61),.358,.078,col,1 if food else 0)
		if food:
			_block(Vector3(x,2.275,3.60),Vector3(.354,.17,.042),col,1)
			_block(Vector3(x,2.17,3.60),Vector3(.276,.065,.042),col,1)
		_block(Vector3(x*.78,.43,2.12),Vector3(.271,.88,.64),PINE)
	_block(Vector3(0,.91,2.12),Vector3(3.76,.115,.82),OAK)
	_block(Vector3(0,3.17,2.47),Vector3(2.52,.56,.11),OAK)
	for y in [.16,.74]:
		_block(Vector3(0,y,2.48),Vector3(3.71,.105,.06),TIMBER)
	# The high hanging sign faces the water.
	var s := 1.0 if food else -1.0
	_block(Vector3(s*1.97,2.11,3.43),Vector3(.116,.12,1.98),OAK)
	for z in [3.59,4.16]:
		_block(Vector3(s*1.97,1.88,z),Vector3(.036,.41,.036),EDGE,3)
	_block(Vector3(s*1.97,1.49,3.88),Vector3(.083,.74,1.02),OAK)
	for y in [1.14,1.84]:
		_block(Vector3(s*1.97,y,3.88),Vector3(.11,.049,1.04),PINE)
	if food:
		for j in [0,2]:
			_produce(Vector3((j-1)*1.15,.976,2.15),j)
		for i in 4:
			_barrel(Vector3((i-1.5)*.76,0,-1.36))
		for j in 2:
			_block(Vector3(0,1.16+j*.6,-1.81),Vector3(3.9,.092,.5),PINE)
			for i in 7:
				_round(Vector3((i-3)*.51,1.21+j*.6,-1.81),[Vector2(.12,0),Vector2(.2,.23),Vector2(.09,.41),Vector2(.12,.45)],RUST if (i+j)%3 else LIME,2)
		for face in [-1,1]:
			var p := Vector3(s*1.97+face*.05,1.51,3.79)
			_round(p,[Vector2(.02,-.15),Vector2(.135,-.08),Vector2(.15,0),Vector2(.13,.08),Vector2(.02,.15)],CANVAS,1,10,Basis.IDENTITY.scaled(Vector3(.12,1,1.85)))
			for d in [-.12,.12]:
				_beam(p+Vector3(0,0,.15),p+Vector3(0,d,.39),.072,.042,CANVAS,1)
	else:
		_smithy()


func _produce(p: Vector3, type: int) -> void:
	for s in [-1,1]:
		_block(p+Vector3(.49*s,.13,0),Vector3(.044,.26,.67),PINE)
		for y in [.065,.2]:
			_block(p+Vector3(0,y,.32*s),Vector3(1,.115,.038),PINE)
	for i in 15:
		var f := p+Vector3((i%5-2)*.18,_rng.randf_range(.23,.29),(floorf(i/5.0)-1)*.18)
		var color: Color = [Color("b33321"),Color("e2aa35"),Color("82953d")][type]
		_round(f,[Vector2(.055,-.07),Vector2(.097,.025),Vector2(.052,.091),Vector2(.002,.083)],color,2,7)
		_block(f+Vector3(0,.094,0),Vector3(.022,.042,.022),OAK)


func _smithy() -> void:
	# Forged head, horn, waist and anvil foot.
	var p := Vector3(-1.21,.98,2.07)
	_round(p,[Vector2(.33,0),Vector2(.21,.14),Vector2(.23,.32),Vector2(.33,.39)],IRON,3,8)
	_block(p+Vector3(0,.41,0),Vector3(.86,.165,.41),SLATE,3)
	_round(p+Vector3(.42,.41,0),[Vector2(.125,0),Vector2(.018,.39)],IRON,3,8,Basis(Vector3.FORWARD,PI/2))
	_block(Vector3(1,1.05,2.05),Vector3(.81,.085,.081),PINE)
	_block(Vector3(.71,1.09,2.05),Vector3(.19,.22,.45),IRON,3)
	for y in [.88,1.54]:
		_block(Vector3(0,y,-.36),Vector3(3.92,.16,.16),OAK)
	for i in 7:
		var x := (i-3)*.53
		_block(Vector3(x,1,-.25),Vector3(.075,2,.075),PINE)
		if i % 2 == 0:
			_round(Vector3(x,1.96,-.25),[Vector2(.07,0),Vector2(.108,.145),Vector2(.004,.52)],Color("acbec1"),3,6)
		else:
			_block(Vector3(x+.05,1.94,-.25),Vector3(.31,.2,.14),IRON,3)
			_block(Vector3(x+.21,1.94,-.25),Vector3(.092,.37,.095),Color("acbec1"),3)
	for face in [-1,1]:
		var c := Vector3(-1.97+face*.056,1.5,3.88)
		_beam(c+Vector3(0,-.24,.22),c+Vector3(0,.19,-.17),.08,.07,CANVAS)
		_beam(c+Vector3(0,.03,-.32),c+Vector3(0,.29,-.04),.15,.069,CANVAS)


func _cage() -> void:
	_round(Vector3.ZERO,[Vector2(.01,-.85),Vector2(.72,-.75),Vector2(.72,-.62),
		Vector2(.47,-.61)],OAK,3,8)
	_round(Vector3.ZERO,[Vector2(.81,.63),Vector2(.81,.74),Vector2(.27,1.1),
		Vector2(.25,1.24),Vector2(.001,1.24)],Color("754f2d"),3,8)
	for i in 6:
		var p := Vector3(sin(i*TAU/6),0,cos(i*TAU/6))*.55
		_block(p,Vector3(.082,1.34,.085),EDGE,3)
	for h in [-.46,0,.46]:
		_round(Vector3.ZERO,[Vector2(.565,h-.034),Vector2(.565,h+.034)],IRON,3,12)


func _pier() -> void:
	const W := Site.HALF_WIDTH
	var joints := [Vector3(0,Site.GROUND-.025,Site.LANDING_START), Vector3(0,Site.LANDING,Site.RAMP_START),
		Vector3(0,Site.PIER_Y,Site.QUAY), Vector3(0,Site.PIER_Y,Site.END)]
	for segment in 3:
		var ramp := segment == 1
		var start: Vector3 = joints[segment]
		var stop: Vector3 = joints[segment+1]
		var basis := Basis(Vector3.RIGHT,atan2(start.y-stop.y,stop.z-start.z))
		var count := roundi(start.distance_to(stop)/.305)
		for i in count:
			var p := start.lerp(stop,(i+.5)/count)
			_block(p-basis.y*.067,Vector3(2*W+_rng.randf_range(-.052,.052),.134,start.distance_to(stop)/count-.009),PINE,0,basis)
			for x in [-1.0,1.0]:
				_block(p+Vector3(x,0,0),Vector3(.03,.011,.03),IRON,3,basis)
		for side: float in [-1.0,1.0]:
			_block((start+stop)*.5+Vector3(side,-.24,0),Vector3(.235,.23,start.distance_to(stop)),TIMBER,0,basis)
			if segment == 0:
				continue
			var previous := Vector3.ZERO
			for i in (3 if ramp else 6):
				var post := start.lerp(stop,i/(3.0 if ramp else 5.0))+Vector3(side*1.28,0,0)
				var top := .95 if ramp or i == 0 else .32
				_round(post,[Vector2(.13,-2.0),Vector2(.14,top),Vector2(.001,top)],TIMBER)
				for j in 3:
					var y := top-.21+j*.044
					_round(post,[Vector2(.151,y),Vector2(.151,y+.042)],ROPE,1)
				if ramp:
					var end := post + (stop-start)/3.0
					previous = post+Vector3.UP*(top-.13)
					for j in range(1,9):
						var a := j/8.0
						var q := post.lerp(end,a)+Vector3.UP*(top-.13-.21*sin(PI*a))
						_beam(previous,q,.046,.046,ROPE,1)
						previous = q
				else:
					_block(post+Vector3(0,top-.05,0),Vector3(.107,.088,.56),OAK)
