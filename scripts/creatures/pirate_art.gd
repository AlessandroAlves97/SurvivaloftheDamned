extends "res://scripts/structures/merchant_art.gd"

# The rig faces local +Z. Reuse the village face contours but give the crew
# separate silhouettes, working clothes and independent limb pivots.
const COATS := ["343e53","754134","315553","562c34","55503d"]
var style: int
var look: int
var cloth: Color
var sash: Color

func limb(parent: Node3D, piece: String, offset: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.position = offset
	parent.add_child(node)
	_s = SurfaceTool.new()
	_s.begin(Mesh.PRIMITIVE_TRIANGLES)
	_s.set_smooth_group(-1)
	match piece:
		"body": _jacket()
		"arm": _sleeve()
		"leg": _boot()
		"face": _portrait()
	_s.generate_normals()
	_paint.vertex_color_use_as_albedo = true
	_paint.vertex_color_is_srgb = true
	_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	_s.set_material(_paint)
	node.mesh = _s.commit()
	return node


func dress(model: int, variant: int) -> void:
	style = model
	look = variant
	smith = true
	skin = Color(["b37451","884b31","cb8963","804633","a46042"][variant%5])
	hair = Color(["301d19","674033","262226","915537"][(variant/5)%4])
	cloth = Color(COATS[(variant/20)%5])
	sash = Color("ae4429") if variant%2 else Color("ba8639")


func _portrait() -> void:
	_head()
	# The eyes in the village rig are normally a separate blinking mesh.
	for s in [-1,1]:
		_oval(Vector3(.051*s,.155,.118),Vector3(.028,.01,.012),CREAM)
		_oval(Vector3(.05*s,.155,.131),Vector3(.011,.01,.004),INK)
		_rod(Vector3(.016*s,.174,.136),Vector3(.081*s,.195,.105),.01,.008,hair)
	_oval(Vector3(.131,.086,.012),Vector3(.012,.016,.012),BRASS)
	if style == 0:
		# Folded tricorn, piping and a single cockade.
		_oval(Vector3(0,.3,0),Vector3(.169,.121,.168),INK)
		var a := Vector3(-.273,.361,-.141)
		var b := Vector3(.273,.361,-.141)
		var c := Vector3(0,.341,.218)
		for pair in [[a,b],[b,c],[c,a]]:
			_rod(pair[0],pair[1],.066,.066,INK)
			_rod(pair[0]+Vector3.UP*.056,pair[1]+Vector3.UP*.056,.012,.012,BRASS)
		_oval(Vector3(-.121,.361,.15),Vector3(.047,.048,.021),sash)
		_oval(Vector3(-.121,.361,.172),Vector3.ONE*.022,BRASS)
	elif style == 1:
		_loft(Vector3.ZERO,[Vector4(.21,.15,.18,0),Vector4(.271,.16,.18,0),Vector4(.35,.135,.16,-.04),Vector4(.372,.005,.004,-.072)],sash)
		_rod(Vector3(.12,.25,-.09),Vector3(.199,.044,-.192),.047,.028,sash,6)
		_rod(Vector3(.12,.25,-.09),Vector3(.245,.12,-.14),.035,.02,sash,5)
	else:
		_oval(Vector3(0,.293,-.043),Vector3(.152,.135,.181),cloth)
		_oval(Vector3(0,.399,-.116),Vector3(.085,.046,.072),cloth)
		_loft(Vector3.ZERO,[Vector4(.214,.164,.182,0),Vector4(.283,.169,.181,0)],cloth.lightened(.16))
	if style == 0 or look%4 == 1:
		_rod(Vector3(-.111,.215,.077),Vector3(.058,.15,.144),.009,.009,INK)
		_oval(Vector3(.056,.157,.135),Vector3(.045,.033,.016),INK)


func _jacket() -> void:
	_rod(Vector3(0,.49,0),Vector3(0,.73,0),.082,.077,skin)
	_loft(Vector3.ZERO,[Vector4(-.042,.213,.165,0),Vector4(.17,.192,.143,0),Vector4(.43,.251,.161,0),
		Vector4(.517,.235,.149,0),Vector4(.576,.083,.089,0)],cloth if style != 1 else CREAM,14)
	if style == 0:
		_loft(Vector3.ZERO,[Vector4(-.26,.265,.195,0),Vector4(.15,.203,.153,0)],cloth)
		for s in [-1,1]:
			_rod(Vector3(.149*s,.54,.074),Vector3(.035*s,.307,.153),.047,.021,sash)
			_oval(Vector3(.248*s,.509,0),Vector3(.11,.052,.115),BRASS)
			for i in 3:
				_oval(Vector3(.073*s,.242+i*.058,.156),Vector3.ONE*.015,BRASS)
	elif style == 1:
		for j in 4:
			var y := .237+j*.072
			_loft(Vector3.ZERO,[Vector4(y,.213+j*.015,.167,0),Vector4(y+.029,.22+j*.015,.167,0)],cloth)
	else:
		_rod(Vector3(-.185,.49,.114),Vector3(.121,.207,.163),.05,.042,LEATHER)
		for i in 5:
			_rod(Vector3(-.14+.046*i,.407-.04*i,.189),Vector3(-.097+.046*i,.46-.04*i,.189),.014,.014,BRASS)
	_loft(Vector3.ZERO,[Vector4(.078,.216,.166,0),Vector4(.188,.214,.161,0)],sash)
	_loft(Vector3.ZERO,[Vector4(.113,.224,.172,0),Vector4(.17,.22,.17,0)],LEATHER)
	_oval(Vector3(0,.14,.178),Vector3(.052,.042,.016),BRASS)
	_oval(Vector3(-.193,.083,.087),Vector3(.072,.099,.075),LEATHER)


func _boot() -> void:
	_rod(Vector3.ZERO,Vector3(0,-.44,.044),.11,.088,Color("453a37"))
	_rod(Vector3(0,-.407,.044),Vector3(0,-.775,0),.097,.083,LEATHER)
	_rod(Vector3(0,-.431,.041),Vector3(0,-.487,.034),.117,.108,TIMBER_BOOT)
	_oval(Vector3(0,-.783,.052),Vector3(.096,.077,.155),LEATHER)
	_oval(Vector3(0,-.84,.06),Vector3(.094,.027,.154),INK)


const TIMBER_BOOT := Color("875234")

func _sleeve() -> void:
	var shirt := CREAM if style == 1 else cloth
	_oval(Vector3(0,-.02,0),Vector3(.097,.098,.101),shirt)
	_rod(Vector3.ZERO,Vector3(0,-.298,-.036),.096,.071,shirt)
	_rod(Vector3(0,-.265,-.035),Vector3(0,-.32,-.037),.082,.085,sash)
	_rod(Vector3(0,-.306,-.036),Vector3(0,-.548,.079),.074,.044,skin if style else cloth)
	_rod(Vector3(0,-.471,.041),Vector3(0,-.544,.078),.067,.056,LEATHER)
	_oval(Vector3(0,-.589,.1),Vector3(.061,.077,.061),skin)
	for i in 4:
		_oval(Vector3(.032,-.554-i*.026,.131),Vector3(.035,.018,.034),skin.lightened(.05),7)
