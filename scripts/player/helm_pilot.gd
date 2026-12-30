extends "res://scripts/structures/merchant_art.gd"

## Small exterior silhouette. The hands rest on the rim, allowing it to slide
## under them as the helm turns. One shared mesh, no extra physics body.
static var _pilot: ArrayMesh


static func at_wheel() -> ArrayMesh:
	if not _pilot:
		_pilot = new()._build(true, "body")
	return _pilot


func _body() -> void:
	var linen := Color("70604a")
	var trousers := Color("3c3934")
	skin = Color("bf805e")
	_loft(Vector3.ZERO, [Vector4(.78,.18,.13,.0), Vector4(.94,.18,.14,.025),
		Vector4(1.22,.225,.15,.085), Vector4(1.37,.238,.14,.125),
		Vector4(1.44,.09,.09,.154)], linen)
	_loft(Vector3.ZERO,[Vector4(.83,.186,.145,.01),Vector4(.897,.19,.144,.02)],LEATHER)
	_rod(Vector3(0,1.37,.133),Vector3(0,1.57,.185),.086,.077,skin)
	_oval(Vector3(0,1.59,.19),Vector3(.122,.165,.134),skin)
	_oval(Vector3(0,1.666,.157),Vector3(.132,.121,.151),Color("382621"))
	_oval(Vector3(0,1.594,.107),Vector3(.128,.113,.096),Color("382621"))
	for side in [-1.0,1.0]:
		var foot := Vector3(.163*side,.09,.085*side)
		var knee := Vector3(.145*side,.453,.083+.047*side)
		_rod(Vector3(.095*side,.84,0),knee,.111,.086,trousers)
		_rod(knee,foot,.09,.065,trousers)
		_oval(foot+Vector3(0,-.016,.04),Vector3(.09,.075,.144),LEATHER)
		var elbow := Vector3(.286*side,1.127,.4)
		var grip := Vector3(.225*side,1.18,.714)
		_rod(Vector3(.182*side,1.342,.111),elbow,.104,.076,linen)
		_rod(elbow,grip,.068,.047,skin)
		_rod(elbow-Vector3(0,-.033,.05),elbow,.087,.087,linen.lightened(.13))
		_oval(grip,Vector3(.054,.068,.055),skin)
		_oval(Vector3(.047*side,1.609,.309),Vector3(.015,.009,.008),INK,6)
