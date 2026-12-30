extends "res://scripts/structures/village_art.gd"

## Playable interior and hatch follow the live plans. The exterior comes from Blender.
const Plans := preload("res://scripts/structures/ship_plans.gd")
const WALNUT := Color("42281d")
const BRASS := Color("bc8747")
var deck: float
var tier: int


func build(level: int) -> ArrayMesh:
	tier = level
	deck = Plans.HEIGHTS[level]
	_rng.seed = 2947 + tier
	_s.begin(Mesh.PRIMITIVE_TRIANGLES)
	_s.set_smooth_group(-1)
	_hold()
	return _finish()


func _planking(half_size: Vector2, y: float) -> void:
	var count := ceili(half_size.x * 2.0 / .235)
	var width := half_size.x * 2.0 / count
	_block(Vector3(0,y-.084,0), Vector3(half_size.x*2,.105,half_size.y*2), WALNUT)
	for i in count:
		var x := -half_size.x + (i+.5)*width
		var z := -half_size.y
		var step := 2.07 + .72*(i%3)
		while z < half_size.y-.01:
			var end := minf(z+step, half_size.y)
			_block(Vector3(x,y-.021,(z+end)*.5),Vector3(width-.006,.042,end-z-.005),PINE)
			z = end
			step = 3.93


func _hold() -> void:
	var h := Plans.hold(tier)
	var y := Plans.HOLD_Y
	var height := deck-y-.12
	_planking(h,y)
	for side in [-1,1]:
		for j in 11:
			var at := y+height*(j+.5)/11
			_block(Vector3(side*(h.x+.055),at,0), Vector3(.13,height/11,h.y*2+.1), TIMBER)
			_block(Vector3(0,at,side*(h.y+.055)), Vector3(2*h.x,height/11,.13), TIMBER)
	var count := ceili(h.y*1.15)
	for i in count+1:
		var z := lerpf(-h.y+.09,h.y-.09,float(i)/count)
		_block(Vector3(0,deck-.216,z),Vector3(h.x*2,.17,.145),OAK)
		for side in [-1,1]:
			var x: float = side*h.x
			_block(Vector3(x,y+height*.5,z),Vector3(.19,height,.145),OAK)
			_beam(Vector3(x,deck-.71,z),Vector3(x-side*.57,deck-.22,z),.15,.135,OAK)
	var p := Vector3(Plans.HATCH.x,deck,Plans.HATCH.y)
	_block(p+Vector3.UP*.038,Vector3(1.28,.072,1.24),WALNUT)
	for i in 6:
		_block(p+Vector3((i-2.5)*.18,.085,0),Vector3(.171,.043,1.06),TIMBER)
	for s in [-1,1]:
		_block(p+Vector3(0,.114,s*.364),Vector3(1.23,.035,.084),IRON,3)
		_block(p+Vector3(s*.421,-(height+.12)/2,0),Vector3(.083,height+.12,.115),PINE)
		for z in [-.36,.36]:
			_block(p+Vector3(s*.51,.14,z),Vector3(.045,.023,.045),BRASS,3)
	_block(p+Vector3(0,.16,.36),Vector3(.28,.077,.072),BRASS,3)
	for i in range(1,ceili((height+.07)/.28)):
		_block(p-Vector3.UP*i*.28,Vector3(.88,.069,.13),TIMBER)
