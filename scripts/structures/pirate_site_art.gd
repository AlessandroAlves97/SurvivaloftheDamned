extends "res://scripts/structures/village_art.gd"

const CLOTH := Color("312e30")
const CRIMSON := Color("993725")
const BONE := Color("f4e4c5")

func build(ship: bool) -> ArrayMesh:
	_rng.seed = 7421
	_s.begin(Mesh.PRIMITIVE_TRIANGLES)
	_s.set_smooth_group(-1)
	if ship:
		_sloop()
	else:
		_tent()
	return _finish()


func _ensign(at: Vector3) -> void:
	_block(at,Vector3(1.25,.8,.026),CLOTH,1)
	for s in [-1,1]:
		var skull := at+Vector3(0,.126,s*.024)
		_block(skull,Vector3(.255,.204,.027),BONE,1)
		_block(skull-Vector3.UP*.129,Vector3(.152,.078,.027),BONE,1)
		for d in [-1,1]:
			_block(skull+Vector3(d*.064,-.016,s*.018),Vector3(.048,.058,.012),INK_FLAG,1)
			_beam(at+Vector3(-.309,-.182+d*.097,s*.028),at+Vector3(.309,-.182-d*.097,s*.028),.042,.014,BONE,1)


const INK_FLAG := Color("201b1a")

func _tent() -> void:
	for z in [-.9,.9]:
		_beam(Vector3(0,-.55,z),Vector3(0,1.93,z),.071,.071,OAK)
	_beam(Vector3(0,1.79,-1.16),Vector3(0,1.79,1.16),.105,.092,TIMBER)
	for s in [-1,1]:
		for i in 5:
			var a := i*.2
			var b := a+.2
			var x := Vector3(s*a*1.4,1.8-1.9*a-.16*sin(a*PI),0)
			var y := Vector3(s*b*1.4,1.8-1.9*b-.16*sin(b*PI),0)
			_quad(x+Vector3.FORWARD,y+Vector3.FORWARD,y+Vector3.BACK,x+Vector3.BACK,CRIMSON if i == 3 else CANVAS,1)
		for z in [-1,1]:
			_beam(Vector3(0,1.78,z),Vector3(1.65*s,-.135,z*1.38),.023,.022,ROPE,1)
			_beam(Vector3(s*1.58,-.5,z*1.32),Vector3(s*1.58,.18,z*1.32),.09,.086,OAK)
	_block(Vector3(0,.06,-.18),Vector3(1.58,.16,1.53),OAK)
	_block(Vector3(.52,.16,-.18),Vector3(.46,.099,1.45),RUST,1)
	_barrel(Vector3(-1.54,-.14,-.42))
	_beam(Vector3(-1.45,-.54,-.85),Vector3(-1.45,3.64,-.85),.086,.083,OAK)
	_ensign(Vector3(-.806,3.18,-.85))
	for i in 9:
		var p := Vector3(.427*sin(i*.698),.058,1.86+.427*cos(i*.698))
		_block(p,Vector3(.25,.246,.264),SLATE,2,Basis(Vector3.UP,i*.698))
		_beam(Vector3(0,.46,1.86),p,.09,.092,OAK)


func _sloop() -> void:
	# Faceted clinker hull, with a narrowed bow at -Z.
	var ribs := [Vector2(-5.9,.025),Vector2(-5.23,1.13),Vector2(-4.18,2.02),Vector2(-2.4,2.19),Vector2(2.6,2.19),Vector2(4.34,2.04),Vector2(4.69,1.8)]
	for i in range(1,ribs.size()):
		var a: Vector2 = ribs[i-1]
		var b: Vector2 = ribs[i]
		for side in [-1,1]:
			var p := Vector3(a.y*side,0,a.x)
			var q := Vector3(b.y*side,0,b.x)
			_quad(Vector3(0,0,a.x),p,q,Vector3(0,0,b.x),PINE,0)
			for j in 7:
				var r := Vector3(1-j*j*.014,1,1)
				var s := Vector3(1-(j+1)*(j+1)*.014,1,1)
				_quad(p*r-Vector3.UP*j*.25,q*r-Vector3.UP*j*.25,q*s-Vector3.UP*(j+1)*.25,p*s-Vector3.UP*(j+1)*.25,CRIMSON if j == 1 else TIMBER,0)
			_beam(p,q,.135,.15,OAK)
			if i != 4:
				for v in [p,q]:
					_beam(v,v+Vector3.UP*.46,.105,.112,OAK)
				_beam(p+Vector3.UP*.46,q+Vector3.UP*.46,.135,.128,TIMBER)
	for i in 21:
		_block(Vector3((i-10)*.189,.002,0),Vector3(.181,.025,8.48),PINE)
	_block(Vector3(0,-.62,4.66),Vector3(3.63,1.21,.11),OAK)
	_block(Vector3(0,.227,4.62),Vector3(3.63,.45,.16),TIMBER)
	for side in [-1,1]:
		for j in range(-2,3,2):
			_beam(Vector3(side*2.12,.03,j),Vector3(side*2.12,.23,j),.136,.164,OAK)
		_barrel(Vector3(side*1.56,.013,-3.42))
		_beam(Vector3(0,6.75,-1.55),Vector3(side*2.02,.12,3.98),.038,.038,ROPE,1)
		_beam(Vector3(side*2.06,5.75,-1.55),Vector3(side*1.88,.12,-4.2),.033,.033,ROPE,1)
		for z in [-.53,.53]:
			_beam(Vector3(side*2.24,.06,z),Vector3(side*2.35,-1.32,z),.055,.055,ROPE)
		for i in 5:
			_block(Vector3(side*(2.25+i*.021),-.1-i*.251,0),Vector3(.13,.078,1.19),PINE)
	_round(Vector3(0,0,-1.55),[Vector2(.2,0),Vector2(.085,7.42)],TIMBER)
	_beam(Vector3(0,-.22,-4.89),Vector3(0,1.16,-7.66),.16,.145,TIMBER)
	_beam(Vector3(0,6.74,-1.55),Vector3(0,1.15,-7.66),.053,.053,ROPE,1)
	_ensign(Vector3(.69,6.91,-1.55))
	for y in [2.42,5.91]:
		_beam(Vector3(-2.47,y,-1.55),Vector3(2.47,y,-1.55),.12,.125,TIMBER)
	for i in 12:
		for j in 8:
			_quad(_sail(i,j),_sail(i+1,j),_sail(i+1,j+1),_sail(i,j+1),CRIMSON if j in [0,7] else (CANVAS if i%3 else LIME),1)


func _sail(i: int,j: int) -> Vector3:
	var t := j/8.0
	var u := i/12.0-.5
	return Vector3(u*(4.86-.48*t),2.42+3.49*t,-1.62-.87*sin(PI*t)*(1-1.5*u*u))
