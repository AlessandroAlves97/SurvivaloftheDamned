extends StaticBody3D

const Parts := preload("res://scripts/items/survival_meshes.gd")

func _ready() -> void:
	collision_layer = 3
	var iron := Parts.material(Color("343c41"))
	var brass := Parts.material(Color("c69348"))
	brass.metallic = .5
	var wood := Parts.material(Color("633b26"))
	Parts.collision_box(self,Vector3(1.34,1.37,.85),.685)
	Parts.box(self,Vector3(1.28,.62,.78),wood,Vector3(0,.31,0))
	Parts.box(self,Vector3(1.36,.08,.86),brass,Vector3(0,.62,0))
	Parts.box(self,Vector3(1.05,.72,.72),iron,Vector3(0,1,0))
	Parts.box(self,Vector3(.93,.61,.045),brass,Vector3(0,1,.37))
	Parts.box(self,Vector3(.88,.56,.05),iron,Vector3(0,1,.386))
	for i in 8:
		var axis := Vector3(cos(i*PI/4),sin(i*PI/4),0)
		var center := Vector3(0,1,.46)
		Parts.shaft(self,center,center+.217*axis,.017,brass)
		Parts.shaft(self,center+.156*axis,center+.156*axis.rotated(Vector3.BACK,PI/4),.019,brass)
	Parts.shaft(self,Vector3(0,1,.38),Vector3(0,1,.51),.067,brass)
	for s in [-1,1]:
		Parts.box(self,Vector3(.08,.13,.11),brass,Vector3(-.46,1+s*.19,.37))
	var label := Label3D.new()
	label.text = "BANCO"
	label.pixel_size = .006
	label.font_size = 42
	label.modulate = Color("ffdb86")
	label.position = Vector3(0,.35,.4)
	add_child(label)


func reachable(player) -> bool:
	return is_visible_in_tree() and not player.is_dead and not player.is_swimming and player.can_access_container(self)


func prompt(player) -> String:
	return "[E] Banco · Depositar ou sacar Ouro" if reachable(player) else ""


func interact(player) -> void:
	player.open_trade(self)
