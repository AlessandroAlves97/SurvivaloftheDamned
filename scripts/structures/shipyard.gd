extends RefCounted

const Plans := preload("res://scripts/structures/ship_plans.gd")
const Furniture := preload("res://scripts/structures/furniture.gd")


static func barrier(player) -> String:
	var raft = player.raft
	if raft.tier >= Plans.LAST:
		return "Seu brigue já atingiu o tamanho máximo."
	if not raft.tier and raft.module_count() < Plans.EXTRA_LIMIT:
		return "Encaixe os quatro módulos de convés da aba Criação."
	if not raft.mast.repaired or not raft.helm.installed:
		return "Conserte o mastro e instale o timão para navegar."
	if player.is_dead or player.is_boarding or player._at_helm or not raft.is_player_on_deck(player) or raft.in_hold(player):
		return "Fique de pé no convés principal, fora do timão."
	if raft.moored_at or raft.mast.sail_raised or raft.linear_velocity_xz.length() > .24 or absf(raft.angular_velocity_y) > .05:
		return "Solte as amarras, recolha a vela e pare em mar aberto."
	var cost: Dictionary = Plans.COSTS[raft.tier+1]
	for id in cost:
		if player.inventory.get(id,0) < cost[id]:
			return "Reúna os materiais indicados no inventário."
	if raft.ship_blocked(raft.tier+1, raft.global_position, raft.global_basis, true):
		return "Sem espaço para o casco. Afaste-se da costa, de píeres e de outros navios."
	return ""


static func upgrade(player, level: int) -> String:
	var raft = player.raft
	if level != raft.tier + 1 or not barrier(player).is_empty():
		return ""
	var old_y: float = raft.deck_height()
	for id in Plans.COSTS[level]:
		player._debit_item(id, Plans.COSTS[level][id])
	raft.linear_velocity_xz = Vector3.ZERO
	raft.angular_velocity_y = 0.0
	raft.fit_hull(level)
	# Keep cargo in place. Use the existing relocation mechanism for outlying
	# extensions or fixtures now in the path of a ladder or a mast.
	var stowed := 0
	for node in Furniture.on_support(raft.placed_structures):
		if node.position.y < 0:
			continue
		var size: Vector2 = node.get_meta("footprint")
		var area := Rect2(Vector2(node.position.x,node.position.z)-size*.5,size).grow(.1)
		var safe := Plans.half(level) - Vector2(.17,.17)
		if not Rect2(-safe,2*safe).encloses(area) or Plans.reserved(level,area,false):
			Furniture.pack(node,player)
			stowed += 1
		else:
			node.position.y = raft.deck_height()
	for child in raft.get_children():
		if not (child.is_in_group("loose_loot") or child.is_in_group("thrown_spear")):
			continue
		if child.position.y >= 0:
			child.position.y += raft.deck_height()-old_y
			if not raft.contains_xz(child.position,Plans.half(level)):
				child.position = Vector3(.0,raft.deck_height()+.08,.0)
	# This strip of the hold did not exist before this upgrade.
	var locker := Vector3(0,Plans.HOLD_Y,-Plans.hold(level).y+.68)
	Furniture.attach(raft.placed_structures,"chest",locker,0)
	player.global_position = raft.get_spawn_position()
	player.velocity = Vector3.ZERO
	player.rotation.y = raft.rotation.y
	player.head.rotation.x = -.22
	var message: String = Plans.NAMES[level] + " pronta. Novo baú no porão."
	if level == Plans.LAST:
		message = "Brigue pronto. Novo baú no porão."
	if stowed:
		message += " Mobília recolhida: %d." % stowed
	return message
