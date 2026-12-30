extends StaticBody3D

const Site := preload("res://scripts/world/harbor_site.gd")
const Meshes := preload("res://scripts/items/survival_meshes.gd")
const MIDDLE := (Site.QUAY + Site.END)*0.5
const HALF_LENGTH := (Site.END - Site.QUAY)*0.5
const DOCK_CENTER := (Site.RAMP_START + Site.END)*.5
const DOCK_RADIUS := (Site.END - Site.RAMP_START)*.5
const TIE_REACH := 1.35

var port: int
var _line: MeshInstance3D


func _ready() -> void:
	add_to_group("village_pier")
	collision_layer = 3


# Both hull and jetty are static physics bodies. Test all four separating axes
# in dock space so a rotated extension can't clip a corner or jam on departure.
func blocks(center: Vector3, axes: Basis, radius: float) -> bool:
	var c := to_local(center)
	var p := Vector2(c.x, c.z - DOCK_CENTER)
	if absf(p.x) > Site.HALF_WIDTH + radius*1.42 or absf(p.y) > DOCK_RADIUS + radius*1.42:
		return false
	var dir := global_basis.inverse() * axes.x
	var x := Vector2(dir.x,dir.z)
	var extent := Vector2(Site.HALF_WIDTH, DOCK_RADIUS)
	var limit := radius*(absf(x.x)+absf(x.y))
	return absf(p.x) < extent.x+limit and absf(p.y) < extent.y+limit \
		and absf(p.dot(x)) < radius+extent.dot(x.abs()) \
		and absf(p.dot(x.orthogonal())) < radius+extent.dot(x.orthogonal().abs())


func tie_points(raft) -> PackedVector3Array:
	var best := TIE_REACH * TIE_REACH
	var pair := PackedVector3Array()
	var r: float = raft.TILE_SIZE*.5-.1
	for side in [-1,1]:
		for i in range(1,6):
			var post := Vector3(side*1.28,Site.PIER_Y+.16,Site.QUAY+i*2.4)
			var relative: Vector3 = raft.to_local(to_global(post))
			for cell in raft._deck_cells:
				var c: Vector3 = raft.tile_center(cell)
				var point := (relative-c).clamp(Vector3(-r,0,-r),Vector3(r,0,r))+c
				var distance := point.distance_squared_to(relative)
				if raft.tier:
					distance = Vector2(point.x-relative.x,point.z-relative.z).length_squared()
				if distance < best:
					best = distance
					pair = PackedVector3Array([post,to_local(raft.to_global(point))])
	return pair


func prompt(player) -> String:
	if not player.raft or player.is_swimming or not player.is_on_floor():
		return ""
	if player.raft.moored_at == self:
		return "[E] Soltar amarras"
	if tie_points(player.raft).is_empty():
		return "Aproxime mais a jangada do píer" if player.raft.is_player_on_deck(player) else ""
	return "[E] Atracar navio" if player.raft.tier else "[E] Atracar jangada"


func interact(player) -> void:
	player.interaction_ray.force_raycast_update()
	if player.interaction_ray.get_collider() != self or prompt(player).is_empty():
		return
	if player.raft.moored_at == self:
		player.raft.release_mooring()
		player._show_feedback("Amarras soltas.")
	elif player.raft.moor(self):
		player._show_feedback("Navio atracado." if player.raft.tier else "Jangada atracada.")


func set_line(pair: PackedVector3Array) -> void:
	if is_instance_valid(_line):
		_line.queue_free()
		_line = null
	if not pair.is_empty():
		_line = Meshes.shaft(self,pair[0],pair[1],.038,Meshes.fiber)
