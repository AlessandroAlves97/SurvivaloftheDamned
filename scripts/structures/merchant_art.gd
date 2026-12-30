extends RefCounted

## Meshes face +Z in the shop's local frame. Separate pivots for the head,
## eyelids, and the forearm presenting a sample. Shared between ports.
static var _cache: Dictionary[String, ArrayMesh] = {}
static var _paint := StandardMaterial3D.new()
const CREAM := Color("ead9af")
const BRASS := Color("e6ac58")
const LEATHER := Color("653424")
const RED := Color("a83428")
const INK := Color("231918")
const IRON := Color("707988")
const TEAL := Color("23625f")
var skin: Color
var hair: Color
var smith: bool
var _s := SurfaceTool.new()


static func part(blacksmith: bool, piece: String) -> ArrayMesh:
	var key := ("smith_" if blacksmith else "grocer_")+piece
	if not _cache.has(key):
		var model := new()
		_cache[key] = model._build(blacksmith,piece)
	return _cache[key]


func _build(blacksmith: bool, piece: String) -> ArrayMesh:
	smith = blacksmith
	skin = Color("995337") if smith else Color("c48056")
	hair = Color("423b38") if smith else Color("43231b")
	_paint.vertex_color_use_as_albedo = true
	_paint.vertex_color_is_srgb = true
	_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	_paint.roughness = .86
	_s.begin(Mesh.PRIMITIVE_TRIANGLES)
	_s.set_smooth_group(-1)
	match piece:
		"face": _head()
		"eyes": _eyes()
		"body": _body()
		"arm": _offer()
	_s.generate_normals()
	_s.set_material(_paint)
	return _s.commit()


# Horizontal contours, each defined by elevation, two radii and a forward offset.
func _loft(origin: Vector3, rows: Array, tint: Color, n := 12, axes := Basis.IDENTITY) -> void:
	_s.set_color(tint)
	var prev := PackedVector3Array()
	for row: Vector4 in rows:
		var ring := PackedVector3Array()
		for i in n:
			var a := TAU*i/n
			ring.append(origin+axes*Vector3(sin(a)*row.y,row.x,cos(a)*row.z+row.w))
		if not prev.is_empty():
			for i in n:
				for v in [prev[i-1],ring[i-1],ring[i],prev[i-1],ring[i],prev[i]]:
					_s.add_vertex(v)
		prev = ring


func _oval(p: Vector3, size: Vector3, tint: Color, n := 10, roll := 0.0) -> void:
	var rows := []
	for i in 7:
		var angle := (i/6.0-.5)*PI
		var r := maxf(.006,cos(angle))
		rows.append(Vector4(sin(angle)*size.y,r*size.x,r*size.z,0))
	_loft(p,rows,tint,n,Basis(Vector3.BACK,roll))


func _rod(a: Vector3,b: Vector3,r: float,t: float,tint: Color,n := 9) -> void:
	var length := a.distance_to(b)
	_loft(a,[Vector4(0,.001,.001,0),Vector4(.0005,r,r,0),Vector4(length,t,t,0),
		Vector4(length+.0005,.001,.001,0)],tint,n,Basis(Quaternion(Vector3.UP,a.direction_to(b))))


func _head() -> void:
	_loft(Vector3.ZERO,[
		Vector4(.006,.043,.054,.058),Vector4(.024,.078,.083,.037),
		Vector4(.073,.109,.112,.015),Vector4(.13,.125,.131,.003),
		Vector4(.165,.124,.126,.001),Vector4(.20,.124,.137,0),
		Vector4(.258,.12,.133,-.006),Vector4(.306,.085,.102,-.009),
		Vector4(.325,.018,.025,-.01)],skin,16)
	for s in [-1,1]:
		_oval(Vector3(s*.123,.128,-.004),Vector3(.025,.046,.023),skin,9,-s*.15)
		_oval(Vector3(s*.13,.128,.01),Vector3(.011,.024,.012),skin.darkened(.21))
		# Two brow segments following the forehead.
		var brow := hair.lightened(.16) if smith else hair
		_rod(Vector3(.018*s,.186,.134),Vector3(.057*s,.202,.123),.009,.011,brow,7)
		_rod(Vector3(.057*s,.202,.123),Vector3(.091*s,.192,.094),.011,.004,brow,7)
		_rod(Vector3(.023*s,.159,.125),Vector3(.071*s,.167,.107),.003,.004,INK,6)
		_rod(Vector3(.071*s,.167,.107),Vector3(.082*s,.16,.101),.004,.001,INK,6)
		_oval(Vector3(s*.017,.111,.135),Vector3(.013,.01,.014),skin)
		_oval(Vector3(s*.015,.106,.145),Vector3(.006,.003,.005),skin.darkened(.53))
		if not smith:
			_rod(Vector3(.018*s,.061,.126),Vector3(.044*s,.069,.115),.006,.002,Color("843528"))
			for i in 3:
				_oval(Vector3(s*(.055+i*.009),.126+.004*(i%2),.122-i*.005),Vector3.ONE*.0026,Color("9b4d32"),6)
			for i in 10:
				var a := TAU*i/10
				var b := TAU*(i+1)/10
				var c := Vector3(.135*s,.065,.008)
				_rod(c+Vector3(.021*sin(a),.031*cos(a),0),c+Vector3(.021*sin(b),.031*cos(b),0),.003,.003,BRASS,6)
	_loft(Vector3.ZERO,[Vector4(.101,.014,.008,.134),Vector4(.115,.021,.019,.145),
		Vector4(.133,.016,.023,.134),Vector4(.192,.011,.008,.125)],skin.lightened(.03),8)
	_oval(Vector3(0,.059,.123),Vector3(.033,.008,.009),Color("a04534"))
	_oval(Vector3(0,.066,.124),Vector3(.027,.005,.008),Color("723226"))
	if smith:
		_beard()
	else:
		_scarf()


func _eyes() -> void:
	for s in [-1,1]:
		var p := Vector3(.051*s,0,.118)
		_oval(p,Vector3(.029,.012,.012),Color("ffefcf"),12,-s*.045)
		_oval(p+Vector3(-s*.001,0,.01),Vector3(.011,.012,.005),Color("432716") if smith else Color("426458"))
		_oval(p+Vector3(-s*.001,0,.014),Vector3(.006,.008,.003),INK)
		_oval(p+Vector3(-.004,.004,.017),Vector3.ONE*.0027,Color("fff9db"),6)


func _beard() -> void:
	_oval(Vector3(0,.231,-.046),Vector3(.137,.119,.126),hair,14)
	for i in 8:
		_oval(Vector3((i-3.5)*.029,.288+.012*sin(i),.048),Vector3(.039,.06,.065),hair.lightened(.04*(i%2)),9,-.41)
	for s in [-1,1]:
		_oval(Vector3(.109*s,.17,.02),Vector3(.023,.109,.065),hair.lightened(.15))
		_oval(Vector3(.081*s,.054,.079),Vector3(.043,.098,.05),hair.lightened(.09),10,-s*.45)
	_loft(Vector3.ZERO,[Vector4(-.072,.045,.022,.105),Vector4(-.039,.081,.052,.088),
		Vector4(.012,.098,.063,.082),Vector4(.054,.086,.045,.086)],hair,12)
	for i in range(-3,4):
		_rod(Vector3(i*.022,.034,.141-abs(i)*.006),Vector3(i*.015,-.078+abs(i)*.009,.12-abs(i)*.005),
			.016,.004,hair.lightened(.12+.11*(abs(i)%2)),7)
	for s in [-1,1]:
		_oval(Vector3(s*.034,.081,.141),Vector3(.045,.015,.017),Color("82766a"),10,-s*.33)
		_rod(Vector3(s*.069,.076,.134),Vector3(s*.088,.047,.121),.012,.006,hair.lightened(.24))
	_rod(Vector3(-.082,.212,.112),Vector3(-.066,.18,.12),.003,.002,skin.lightened(.25))


func _scarf() -> void:
	_oval(Vector3(0,.17,-.074),Vector3(.147,.164,.13),hair,14)
	_oval(Vector3(.042,.158,-.196),Vector3(.09,.104,.09),hair,10)
	for s in [-1,1]:
		_oval(Vector3(.106*s,.191,.045),Vector3(.031,.083,.05),hair,9,s*.25)
		_oval(Vector3(.057*s,.25,.105),Vector3(.079,.046,.035),hair,10,s*.36)
	for j in 6:
		_oval(Vector3(-.136-j*.004,.093-j*.05,-.06+j*.036),
			Vector3(.044-j*.002,.059,.044-j*.002),hair.lightened(.037*(j%2)),8,.3 if j%2 else -.3)
	_rod(Vector3(-.155,-.179,.122),Vector3(-.155,-.154,.118),.029,.031,BRASS)
	_loft(Vector3.ZERO,[Vector4(.226,.147,.177,-.017),Vector4(.265,.158,.182,-.012),
		Vector4(.318,.139,.155,-.023),Vector4(.355,.086,.113,-.05),Vector4(.365,.002,.002,-.071)],RED,16,Basis(Vector3.BACK,-.066))
	for h in [.239,.276]:
		_loft(Vector3.ZERO,[Vector4(h,.158,.185,-.014),Vector4(h+.007,.159,.185,-.014)],Color("e09554"),16,Basis(Vector3.BACK,-.066))
	_oval(Vector3(.142,.22,-.055),Vector3(.043,.048,.052),RED)
	_rod(Vector3(.14,.22,-.051),Vector3(.195,.116,-.078),.031,.016,RED,5)


func _body() -> void:
	var shirt := Color("53585a") if smith else CREAM
	var apron := Color("86442a") if smith else TEAL
	for s in [-1,1]:
		var foot := Vector3(.146*s,.089,.05*s)
		_rod(foot,Vector3(.103*s,.87,0),.081,.115,Color("393333"))
		_oval(foot+Vector3.BACK*.043,Vector3(.092,.082,.168),LEATHER)
		_rod(foot,foot+Vector3.UP*.26,.09,.096,LEATHER)
		_rod(foot+Vector3.UP*.26,foot+Vector3.UP*.31,.109,.106,Color("824c2d"))
	_loft(Vector3.ZERO,[Vector4(.77,.2,.126,0),Vector4(.99,.187,.134,0),
		Vector4(1.24,.23,.157,.01),Vector4(1.35,.249,.142,0),Vector4(1.41,.208,.115,0),
		Vector4(1.45,.08,.089,0)],shirt,14)
	_rod(Vector3(0,1.38,0),Vector3(0,1.57,0),.102,.071,skin)
	if not smith:
		_loft(Vector3.ZERO,[Vector4(.185,.312,.212,0),Vector4(.85,.21,.16,0),Vector4(1,.18,.147,0)],TEAL)
		_loft(Vector3.ZERO,[Vector4(.216,.314,.214,0),Vector4(.25,.311,.209,0)],Color("d9ac63"))
	_loft(Vector3.ZERO,[Vector4(.558 if smith else .78,.237,.163,.009),Vector4(1,.196,.149,.012),
		Vector4(1.12,.209,.157,.016),Vector4(1.245,.221,.164,.024)],apron)
	_loft(Vector3.ZERO,[Vector4(.958,.216,.164,.014),Vector4(1.035,.208,.16,.014)],LEATHER)
	for s in [-1,1]:
		_rod(Vector3(.148*s,1.421,-.015),Vector3(.127*s,1.22,.161),.036,.033,apron,6)
		_oval(Vector3(.124*s,1.259,.156),Vector3(.023,.023,.01),BRASS)
		_rod(Vector3(.063*s,.965,.178),Vector3(.063*s,1.026,.178),.009,.009,BRASS)
		_shoulder(s,shirt)
	for y in [.965,1.026]:
		_rod(Vector3(-.064,y,.178),Vector3(.064,y,.178),.009,.009,BRASS)
	if smith:
		_rod(Vector3(-.103,1.398,.091),Vector3(.103,1.398,.091),.049,.049,RED,10)
		_rod(Vector3(-.138,1.17,.161),Vector3(.138,1.17,.161),.014,.014,LEATHER)
		for i in 3:
			_rod(Vector3(-.088+i*.045,1.13,.17),Vector3(-.098+i*.048,1.235-.012*i,.183),.012,.01,IRON)
	else:
		for s in [-1,1]:
			_rod(Vector3(.082*s,1.449,.072),Vector3(0,1.31,.158),.007,.007,BRASS)
			_rod(Vector3(s*.052,1.238,.189),Vector3(-s*.047,1.159,.174),.005,.005,CREAM)
		_oval(Vector3(0,1.312,.162),Vector3(.024,.029,.009),BRASS)
	# Resting hand.
	_rod(Vector3(-.314,1.053,.083),Vector3(-.238,1.018,.391),.07,.045,skin)
	_rod(Vector3(-.26,1.025,.332),Vector3(-.25,1.022,.369),.056,.056,LEATHER if smith else BRASS)
	_oval(Vector3(-.22,1.029,.424),Vector3(.059,.039,.069),skin)
	for i in 4:
		var tip := Vector3(-.269+.025*i,1.019,.524-abs(i-2)*.012)
		_rod(tip+Vector3(-.011,.016,-.072),tip,.015,.011,skin)
	_rod(Vector3(-.19,1.029,.411),Vector3(-.133,1.017,.468),.023,.014,skin)


func _shoulder(s: int, shirt: Color) -> void:
	var shoulder := Vector3(.222*s,1.339,0)
	var elbow := Vector3(.314*s,1.053,.083)
	_oval(shoulder,Vector3(.108,.095,.112),shirt)
	_rod(shoulder,elbow,.092,.071,skin)
	_oval(elbow,Vector3(.071,.071,.074),skin)
	_rod(shoulder,shoulder.lerp(elbow,.7),.103,.099,shirt)
	_rod(shoulder.lerp(elbow,.56),shoulder.lerp(elbow,.72),.106,.103,shirt.lightened(.2))


func _offer() -> void:
	var wrist := Vector3(-.085,.076,.293)
	_rod(Vector3.ZERO,wrist,.071,.044,skin)
	_rod(wrist*.55,wrist*.9,.066,.051,LEATHER if smith else BRASS)
	if smith:
		_oval(wrist+Vector3(0,.012,.057),Vector3(.059,.075,.067),skin)
		for i in 4:
			var p := wrist+Vector3(.025,i*.029-.034,.075)
			_rod(p,p+Vector3(-.071,0,.023),.017,.014,skin)
		_rod(wrist+Vector3(0,.059,.034),wrist+Vector3(-.043,.025,.115),.024,.017,skin)
		var grip := wrist+Vector3(-.014,-.096,.065)
		_rod(grip,grip+Vector3(.072,.394,0),.024,.021,Color("98562e"))
		var c := grip+Vector3(.06,.336,0)
		_rod(c+Vector3(-.132,.024,0),c+Vector3(.12,-.022,0),.076,.061,IRON,4)
		_rod(c+Vector3(-.139,.026,0),c+Vector3(-.123,.021,0),.079,.079,Color("aba69b"),4)
	else:
		_oval(wrist+Vector3(-.036,.001,.043),Vector3(.073,.037,.076),skin)
		for i in 4:
			var p := wrist+Vector3(-.085+.027*i,0,.091)
			_rod(p,p+Vector3(-.022,.046,.036),.015,.011,skin)
		_rod(wrist+Vector3(.022,0,.041),wrist+Vector3(.028,.065,.067),.022,.013,skin)
		var apple := wrist+Vector3(-.051,.079,.058)
		_oval(apple,Vector3(.074,.071,.074),Color("bd3721"),12)
		_rod(apple+Vector3.UP*.061,apple+Vector3(.009,.092,0),.005,.004,LEATHER)
		_oval(apple+Vector3(-.021,.089,0),Vector3(.036,.013,.013),Color("81953d"),8,-.34)
